import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/models/episode_catch_up.dart';
import 'package:flutter/material.dart';

import '../../models/episode_practice.dart';

class EpisodeSummary extends StatelessWidget {
  const EpisodeSummary({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final sample = EpisodePractice();
    sample.apply(sample.through(5));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Summary(sample),
      Row(children: [
        Icon(Icons.done_all_rounded, color: context.colors.secondary),
        const SizedBox(width: 10),
        Expanded(
            child: Text('Through S2 E5 · ${sample.count} episodes',
                style:
                    theme.bodyMedium?.copyWith(fontWeight: FontWeight.w700))),
      ]),
    ]);
  }
}

class EpisodeResult extends StatelessWidget {
  const EpisodeResult({
    super.key,
    required this.sample,
    required this.range,
    required this.undone,
    required this.onUndo,
  });
  final EpisodePractice sample;
  final EpisodeRange range;
  final bool undone;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final end = range.end;
    final next = range.next;
    final count = range.changes.length;
    final theme = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(
          liveRegion: true,
          header: true,
          child: Text(
              undone
                  ? 'Progress restored'
                  : 'Caught up to S${end.seasonNumber} E${end.episodeNumber}',
              style: theme.headlineSmall)),
      const SizedBox(height: 8),
      Text(
          undone
              ? 'Undo only removes the new ticks. Any episodes you marked before are still there.'
              : '${range.description} ${range.total == 1 ? 'now counts' : 'now count'} as watched.',
          style: theme.bodyMedium),
      _Summary(sample),
      if (!undone)
        Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
                color: context.colors.surfaceElevated,
                borderRadius: BorderRadius.circular(12)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  '$count ${count == 1 ? 'episode' : 'episodes'} marked watched',
                  style:
                      theme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
              Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    Text(next == null
                        ? 'All released episodes watched'
                        : 'Up next · S${next.seasonNumber} E${next.episodeNumber}'),
                    TextButton(onPressed: onUndo, child: const Text('Undo')),
                  ]),
            ])),
    ]);
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.sample);
  final EpisodePractice sample;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: LayoutBuilder(builder: (context, constraints) {
          final stack = constraints.maxWidth < 268 ||
              MediaQuery.textScalerOf(context).scale(14) > 19;
          final poster = ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: Image.asset(EpisodePractice.poster,
                  width: stack ? 70 : 88,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true));
          final progress =
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Severance', style: theme.titleMedium),
            for (final (index, length) in EpisodePractice.lengths.indexed)
              _SeasonTicks(sample: sample, season: index + 1, length: length),
          ]);
          return stack
              ? Column(children: [poster, const SizedBox(height: 12), progress])
              : Row(children: [
                  poster,
                  const SizedBox(width: 14),
                  Expanded(child: progress)
                ]);
        }));
  }
}

class _SeasonTicks extends StatelessWidget {
  const _SeasonTicks(
      {required this.sample, required this.season, required this.length});
  final EpisodePractice sample;
  final int season;
  final int length;

  @override
  Widget build(BuildContext context) {
    final ticks = List.generate(length, (i) => sample.watched(season, i + 1));
    final count = ticks.where((on) => on).length;
    final style = Theme.of(context).textTheme.labelMedium;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 9),
      Wrap(alignment: WrapAlignment.spaceBetween, spacing: 6, children: [
        Text('Season $season', style: style),
        Text('$count of $length',
            style: style?.copyWith(color: context.colors.secondary)),
      ]),
      const SizedBox(height: 5),
      ExcludeSemantics(
          child: Row(children: [
        for (int i = 0; i < 10; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
              child: AspectRatio(
                  aspectRatio: 1,
                  child: i >= length
                      ? null
                      : DecoratedBox(
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: ticks[i]
                                  ? context.colors.secondary
                                  : context.colors.tabBarBorder),
                          child: ticks[i]
                              ? FittedBox(
                                  child: Icon(Icons.check_rounded,
                                      color: context.colors.background))
                              : null,
                        ))),
        ],
      ])),
    ]);
  }
}
