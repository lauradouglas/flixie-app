import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'search_mode.dart';

class SearchQueryField extends StatelessWidget {
  const SearchQueryField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.query,
    required this.mode,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final String query;
  final SearchMode mode;
  final ValueChanged<String> onChanged, onSubmitted;
  final VoidCallback onClear;
  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(16);
    final small = MediaQuery.sizeOf(context).width < 22 * scale;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 6, 0, 6),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        style: TextStyle(
            color: context.colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          hintText: small ? 'Search' : mode.hintText,
          hintStyle: TextStyle(
              color: context.colors.light,
              fontSize: 16,
              fontWeight: FontWeight.w500),
          prefixIcon: Icon(Icons.search_rounded,
              color: context.colors.primaryText, size: 25),
          suffixIcon: query.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: Icon(Icons.close_rounded, color: context.colors.medium),
                  onPressed: onClear),
          filled: true,
          fillColor: context.colors.surfaceElevated,
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Theme.of(context).dividerColor)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  BorderSide(color: context.colors.primaryText, width: 1.5)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        ),
      ),
    );
  }
}

class SearchModeSelector extends StatelessWidget {
  const SearchModeSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final SearchMode value;
  final ValueChanged<SearchMode> onChanged;
  static const _more = [SearchMode.companies, SearchMode.collections];
  Future<void> _pick(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final result = await showModalBottomSheet<SearchMode>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: context.colors.surface,
        constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .8, maxWidth: 600),
        builder: (context) => SafeArea(
            top: false,
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                Text('More search options',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                for (final mode in _more) ...[
                  if (mode != _more.first) const Divider(height: 1),
                  ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading:
                          Icon(mode.icon, color: context.colors.primaryText),
                      title: Text(mode.label),
                      trailing: Icon(
                          mode == value ? Icons.check : Icons.chevron_right),
                      onTap: () => Navigator.pop(context, mode)),
                ],
              ],
            )));
    if (result != null && context.mounted) onChanged(result);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final scaler = MediaQuery.textScalerOf(context);
        final full = box.maxWidth >= scaler.scale(510);
        final modes = <SearchMode?>[
          SearchMode.all,
          SearchMode.movies,
          SearchMode.shows,
          SearchMode.people,
          if (full) ..._more else null
        ];
        final size = box.maxWidth < 320 ? 13.5 : 15.0;
        final style = DefaultTextStyle.of(context)
            .style
            .copyWith(fontSize: size, fontWeight: FontWeight.w800);
        String label(SearchMode? m) =>
            m?.label ?? (_more.contains(value) ? value.label : 'More');
        final widths = modes.map((m) {
          final t = TextPainter(
              text: TextSpan(text: label(m), style: style),
              maxLines: 1,
              textDirection: Directionality.of(context),
              textScaler: scaler)
            ..layout();
          final width = (t.width.ceilToDouble() + (m == null ? 21 : 2))
              .clamp(44.0, double.infinity);
          t.dispose();
          return width;
        }).toList();
        final gap = ((box.maxWidth - widths.reduce((a, b) => a + b)) /
                (modes.length - 1))
            .clamp(10.0, 42.0);
        return Container(
            height: 32 + scaler.scale(size) * 1.2,
            decoration: BoxDecoration(
                border: Border(
                    bottom: BorderSide(color: Theme.of(context).dividerColor))),
            child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: modes.length,
                separatorBuilder: (_, __) => SizedBox(width: gap),
                itemBuilder: (context, index) {
                  final m = modes[index];
                  final selected =
                      m == value || m == null && _more.contains(value);
                  return Semantics(
                      selected: selected,
                      button: true,
                      child: InkWell(
                          onTap: () =>
                              m == null ? _pick(context) : onChanged(m),
                          child: Container(
                              width: widths[index],
                              decoration: BoxDecoration(
                                  border: Border(
                                      bottom: BorderSide(
                                          width: 3,
                                          color: selected
                                              ? context.colors.primaryText
                                              : Colors.transparent))),
                              child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(label(m),
                                        style: style.copyWith(
                                            fontWeight: selected
                                                ? FontWeight.w800
                                                : FontWeight.w700,
                                            color: selected
                                                ? context.colors.white
                                                : context.colors.medium)),
                                    if (m == null)
                                      Icon(Icons.expand_more,
                                          size: 18,
                                          color: context.colors.medium),
                                  ]))));
                }));
      });
}
