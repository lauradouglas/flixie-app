import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'home_continue_watching_cue.dart';

/// Shared Home progress cards; additional shows open in a lazy sheet.
/// The personal cue mounts one card, while the lower rail mounts up to three.
class ContinueWatchingCarousel extends StatelessWidget {
  const ContinueWatchingCarousel(
      {super.key,
      required this.shows,
      required this.onTap,
      this.onRemove,
      this.heading,
      this.contentPadding = const EdgeInsets.symmetric(horizontal: 16),
      this.previewLimit = 3})
      : assert(previewLimit > 0);
  final List<ContinueWatchingShow> shows;
  final ValueChanged<ContinueWatchingShow> onTap;
  final ValueChanged<ContinueWatchingShow>? onRemove;
  final EdgeInsetsGeometry contentPadding;
  final int previewLimit;

  /// Home groups the all-shows action with its heading. Other callers can keep
  /// their existing external section heading and footer action.
  final String? heading;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final padding = contentPadding.resolve(Directionality.of(context));
        final available = box.maxWidth - padding.horizontal;
        final width = shows.length == 1 || previewLimit == 1
            ? available
            : available >= 700
                ? (available - 12) / 2
                : available * .94;
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (heading != null) ...[
                Padding(padding: contentPadding, child: _heading(context)),
                const SizedBox(height: 8),
              ],
              SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: contentPadding,
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0;
                            i < shows.length && i < previewLimit;
                            i++) ...[
                          if (i > 0) const SizedBox(width: 12),
                          SizedBox(
                              key: ValueKey('continue-slot-${shows[i].showId}'),
                              width: width,
                              child: _card(shows[i])),
                        ],
                      ])),
              if (heading == null && shows.length > previewLimit)
                Padding(
                    padding: contentPadding,
                    child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                            onPressed: () => _all(context),
                            child: Text('See all ${shows.length} shows')))),
            ]);
      });

  Widget _heading(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleLarge;
    final title =
        Semantics(header: true, child: Text(heading!, style: titleStyle));
    if (shows.length <= previewLimit) return title;
    final label = 'All (${shows.length})';
    final actionStyle = Theme.of(context).textTheme.labelLarge;
    final action = Semantics(
        button: true,
        excludeSemantics: true,
        label: 'All ${shows.length} continuing shows',
        child: TextButton(
            key: const ValueKey('continue-watching-all'),
            style: TextButton.styleFrom(
                foregroundColor: context.colors.primaryText,
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                textStyle: actionStyle),
            onPressed: () => _all(context),
            child: Text(label)));
    return LayoutBuilder(builder: (context, box) {
      double width(String value, TextStyle? style) {
        final painter = TextPainter(
            text: TextSpan(text: value, style: style),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context))
          ..layout();
        final result = painter.width;
        painter.dispose();
        return result;
      }

      final actionWidth =
          (width(label, actionStyle) + 16).clamp(44, double.infinity);
      if (width(heading!, titleStyle) + 8 + actionWidth > box.maxWidth) {
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              title,
              Align(alignment: AlignmentDirectional.centerEnd, child: action),
            ]);
      }
      return Row(
          children: [Expanded(child: title), const SizedBox(width: 8), action]);
    });
  }

  Widget _card(ContinueWatchingShow show,
          {VoidCallback? onOpen, VoidCallback? remove}) =>
      HomeContinueWatchingCue(
          key: ValueKey('continue-actions-${show.showId}'),
          show: show,
          showHeading: false,
          padding: EdgeInsets.zero,
          onOpen: onOpen ?? () => onTap(show),
          onRemove: onRemove == null ? null : remove ?? () => onRemove!(show));

  Future<void> _all(BuildContext context) async {
    final owner = context.read<AuthProvider?>()?.dbUser?.id;
    await showFlixiePromptSheet<void>(
        context: context,
        maxHeightFraction: .9,
        builder: (sheetContext) {
          final actor = sheetContext.watch<AuthProvider?>()?.dbUser?.id;
          if (owner == null || actor != owner) {
            return TextButton(
                onPressed: () => Navigator.pop(sheetContext),
                child: const Text('Return to Home'));
          }
          return SizedBox(
              height: MediaQuery.sizeOf(sheetContext).height * .72,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Continue watching',
                        style: Theme.of(sheetContext).textTheme.titleLarge),
                    const SizedBox(height: 12),
                    Expanded(
                        child: ListView.separated(
                            scrollCacheExtent:
                                const ScrollCacheExtent.pixels(0),
                            itemCount: shows.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, i) => _card(shows[i], onOpen: () {
                                  Navigator.pop(sheetContext);
                                  onTap(shows[i]);
                                }, remove: () {
                                  Navigator.pop(sheetContext);
                                  onRemove?.call(shows[i]);
                                }))),
                  ]));
        });
  }
}
