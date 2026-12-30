import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

enum WatchlistView { saved, shared, watched }

class WatchlistLibrarySwitch extends StatelessWidget {
  const WatchlistLibrarySwitch({
    super.key,
    required this.view,
    required this.onChanged,
    required this.showShared,
    required this.requests,
  });
  final WatchlistView view;
  final bool showShared;
  final int requests;
  final ValueChanged<WatchlistView> onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth > 510;
        return Semantics(
          container: true,
          label: 'Your viewing library',
          child: DecoratedBox(
            decoration: BoxDecoration(
                border: Border(
                    bottom: BorderSide(color: context.colors.tabBarBorder))),
            child: Wrap(
              alignment:
                  wide ? WrapAlignment.start : WrapAlignment.spaceBetween,
              spacing: wide ? 32 : 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final (value, label) in [
                  (WatchlistView.saved, 'Watchlist'),
                  if (showShared) (WatchlistView.shared, 'Saved for us'),
                  (WatchlistView.watched, 'Watched')
                ])
                  LibraryTab(
                    key: ValueKey('watchlist-view-${value.name}'),
                    label: label,
                    selected: value == view,
                    fontSize: box.maxWidth < 330 ? 15 : 17,
                    badge: value == WatchlistView.shared ? requests : 0,
                    onTap: () => onChanged(value),
                  ),
              ],
            ),
          ),
        );
      });
}

class LibraryTab extends StatelessWidget {
  const LibraryTab(
      {super.key,
      required this.label,
      required this.selected,
      required this.onTap,
      this.fontSize = 15,
      this.count,
      this.badge = 0});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double fontSize;
  final int? count;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
        button: true,
        selected: selected,
        child: InkWell(
            onTap: onTap,
            child: Container(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 44),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                    border: Border(
                        bottom: BorderSide(
                            width: 3,
                            color: selected
                                ? colors.primaryText
                                : Colors.transparent))),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Flexible(
                      child: Text(label,
                          style: TextStyle(
                              fontSize: fontSize,
                              fontWeight:
                                  selected ? FontWeight.w800 : FontWeight.w600,
                              letterSpacing: -.35,
                              color: selected
                                  ? colors.textPrimary
                                  : colors.light))),
                  if (selected && count != null) ...[
                    const SizedBox(width: 5),
                    Text('$count',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: colors.primaryText))
                  ],
                  if (badge > 0) ...[
                    const SizedBox(width: 5),
                    Badge.count(
                        count: badge,
                        backgroundColor: colors.primaryText,
                        textColor: colors.background)
                  ]
                ]))));
  }
}
