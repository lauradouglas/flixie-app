import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/guides/presentation/widgets/guide_intro.dart';
import 'package:flutter/material.dart';

import '../../models/app_update.dart';
import 'highlight_artwork.dart';

/// Only the art needs a fixed height. All captions and actions can reflow
/// in the host's scroll view at the viewer's preferred text size.
class UpdateHighlights extends StatefulWidget {
  const UpdateHighlights(
      {super.key, required this.update, required this.onStart});
  final AppUpdate update;
  final void Function(Walkthrough, GuideStart) onStart;

  @override
  State<UpdateHighlights> createState() => _UpdateHighlightsState();
}

class _UpdateHighlightsState extends State<UpdateHighlights> {
  final _pages = PageController(keepPage: false);
  int _index = 0;
  double _drag = 0;
  int get _count =>
      widget.update.highlights.length + (widget.update.notes.isEmpty ? 0 : 1);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int index) {
    if (index < 0 || index >= _count) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(index);
    } else {
      _pages.animateToPage(index,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cards = widget.update.highlights;
    final current = cards.elementAtOrNull(_index);
    final theme = Theme.of(context).textTheme;
    return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) => _drag = 0,
        onHorizontalDragUpdate: (details) => _drag += details.delta.dx,
        onHorizontalDragEnd: (details) {
          final speed = details.primaryVelocity ?? 0;
          if (speed.abs() < 90 && _drag.abs() < 48) return;
          final left = (speed.abs() >= 90 ? speed : _drag) < 0;
          final forward =
              left == (Directionality.of(context) == TextDirection.ltr);
          _go(_index + (forward ? 1 : -1));
        },
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Keep the same controller attached while the text-only page is visible.
          Offstage(
              offstage: current == null,
              child: SizedBox(
                  height: 160,
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: _count,
                    allowImplicitScrolling: true,
                    onPageChanged: (index) => setState(() => _index = index),
                    itemBuilder: (_, index) => index < cards.length
                        ? HighlightArtwork(feature: cards[index])
                        : const SizedBox.shrink(),
                  ))),
          Row(children: [
            IconButton(
                tooltip: 'Previous highlight',
                onPressed: _index > 0 ? () => _go(_index - 1) : null,
                icon: const Icon(Icons.chevron_left_rounded)),
            Expanded(
                child: Semantics(
                    liveRegion: true,
                    label: 'Highlight ${_index + 1} of $_count',
                    child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (int i = 0; i < _count; i++)
                            Container(
                                width: i == _index ? 22 : 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: i == _index
                                      ? context.colors.primaryText
                                      : context.colors.medium
                                          .withValues(alpha: .45),
                                  borderRadius: BorderRadius.circular(5),
                                )),
                        ]))),
            IconButton(
                tooltip: 'Next highlight',
                onPressed: _index + 1 < _count ? () => _go(_index + 1) : null,
                icon: const Icon(Icons.chevron_right_rounded)),
          ]),
          Semantics(
              header: true,
              liveRegion: true,
              child: Text(current?.title ?? 'Other improvements',
                  style: theme.headlineSmall)),
          if (current == null)
            UpdateNotes(update: widget.update)
          else ...[
            const SizedBox(height: 6),
            Text(current.summary,
                style: theme.bodyMedium?.copyWith(color: context.colors.light)),
          ],
          if (current?.guide case final lesson?) ...[
            const SizedBox(height: 16),
            GuideActions(onStart: (start) => widget.onStart(lesson, start)),
            const SizedBox(height: 6),
            Text(lesson.title, style: theme.titleMedium),
            GuideIntro(guide: lesson, stepsOnly: true),
          ],
        ]));
  }
}

class UpdateNotes extends StatelessWidget {
  const UpdateNotes({super.key, required this.update});
  final AppUpdate update;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (update.highlights.isEmpty &&
          update.notes.isNotEmpty &&
          update.walkthrough != null) ...[
        const SizedBox(height: 22),
        Text('Other improvements', style: theme.titleLarge),
      ],
      for (final note in update.notes)
        Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                  padding: const EdgeInsets.only(top: 7, right: 12),
                  child: Icon(Icons.circle,
                      size: 7, color: context.colors.primaryText)),
              Expanded(child: Text(note, style: theme.bodyMedium)),
            ])),
    ]);
  }
}
