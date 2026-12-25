import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

import '../../models/walkthrough.dart';
import 'episode_summary.dart';
import 'film_examples.dart';

class GuideIntro extends StatelessWidget {
  const GuideIntro(
      {super.key, required this.guide, this.title, this.stepsOnly = false});
  final Walkthrough guide;
  final String? title;
  final bool stepsOnly;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (!stepsOnly) ...[
        Semantics(
            header: true,
            child: Text(title ?? guide.title, style: theme.headlineMedium)),
        const SizedBox(height: 4),
      ],
      for (final (index, (before, action, after)) in guide.steps.indexed)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: MergeSemantics(
              child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${index + 1}.',
                  style: theme.bodyMedium?.copyWith(
                      color: context.colors.primaryText,
                      fontWeight: FontWeight.w800)),
              const SizedBox(width: 10),
              Expanded(
                  child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: before),
                        TextSpan(
                            text: action,
                            style: TextStyle(
                                color: context.colors.textPrimary,
                                fontWeight: FontWeight.w800)),
                        TextSpan(text: after),
                      ]),
                      style: theme.bodyMedium
                          ?.copyWith(color: context.colors.light))),
            ],
          )),
        ),
      if (!stepsOnly)
        if (guide == Walkthrough.episodeCatchUp)
          const EpisodeSummary()
        else
          FilmPreview(guide: guide),
    ]);
  }
}

class GuideActions extends StatelessWidget {
  const GuideActions({super.key, required this.onStart});
  final ValueChanged<GuideStart> onStart;

  @override
  Widget build(BuildContext context) {
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
              onPressed: () => onStart(GuideStart.trailer),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text(
                  'Watch trailer · ${Walkthrough.trailerSeconds}s',
                  textAlign: TextAlign.center)),
          const SizedBox(height: 6),
          TextButton(
              onPressed: () => onStart(GuideStart.practice),
              child: const Text('Try it yourself')),
        ]);
  }
}
