import 'dart:math' as math;

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/features/movies/models/episode_catch_up.dart';
import 'package:flutter/material.dart';

import '../../models/episode_practice.dart';
import 'guide_target.dart';

class EpisodeShortcutExample extends StatelessWidget {
  const EpisodeShortcutExample({
    super.key,
    required this.sample,
    required this.showEpisodes,
    required this.onEpisodes,
    required this.onOpen,
    required this.onTick,
    required this.onSeason,
  });

  final EpisodePractice sample;
  final bool showEpisodes;
  final VoidCallback onEpisodes, onOpen, onTick;
  final ValueChanged<int> onSeason;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final selected = sample.watched(sample.season, 5);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GuideInstruction(
          showEpisodes ? 'Find the double tick' : 'Open Episodes',
          showEpisodes
              ? 'In Episodes, tap “Mark watched up to…” above the list. The tick beside an episode marks just that one.'
              : 'Start on the show’s page. Tap Episodes to see your seasons.'),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: context.colors.background,
            borderRadius: BorderRadius.circular(14)),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(EpisodePractice.poster,
                    width: 58, excludeFromSemantics: true)),
            const SizedBox(width: 14),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('Severance', style: theme.titleMedium),
                  const SizedBox(height: 4),
                  Text('2 seasons · 19 episodes', style: theme.bodySmall),
                ])),
          ]),
          const SizedBox(height: 12),
          Wrap(
              alignment: WrapAlignment.spaceAround,
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Overview', style: theme.bodyMedium),
                if (!showEpisodes)
                  GuideTarget(
                      child: TextButton(
                          onPressed: onEpisodes, child: const Text('Episodes')))
                else
                  Container(
                      alignment: Alignment.center,
                      constraints:
                          const BoxConstraints(minHeight: 48, maxWidth: 104),
                      decoration: BoxDecoration(
                          border: Border(
                              bottom: BorderSide(
                                  width: 3,
                                  color: context.colors.primaryText))),
                      child: Text('Episodes',
                          style: theme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w700))),
                Text('Ratings', style: theme.bodyMedium),
              ]),
          const SizedBox(height: 14),
          if (!showEpisodes) ...[
            Text('Episode progress', style: theme.titleMedium),
            Text('${sample.count} of 19 episodes watched',
                style: theme.bodyMedium),
          ] else ...[
            Wrap(spacing: 8, children: [
              for (int season = 1; season <= 2; season++)
                FlixiePill.choice(
                    showCheckmark: false,
                    label: Text('Season $season'),
                    selected: season == sample.season,
                    onSelected: (_) => onSeason(season)),
            ]),
            Row(children: [
              Expanded(child: Text('Hide spoilers', style: theme.bodyMedium)),
              ExcludeSemantics(
                  child: Switch(
                      value: true,
                      onChanged: null,
                      trackColor:
                          WidgetStatePropertyAll(context.colors.primary),
                      thumbColor: const WidgetStatePropertyAll(Colors.white))),
            ]),
            const SizedBox(height: 6),
            GuideTarget(
                child: InkWell(
                    onTap: onOpen,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 14),
                        child: Row(children: [
                          Icon(Icons.done_all_rounded,
                              color: context.colors.primaryText),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text('Mark watched up to…',
                                    style: theme.titleMedium),
                                Text('Includes earlier seasons',
                                    style: theme.bodyMedium?.copyWith(
                                        color: context.colors.light)),
                              ])),
                          const Icon(Icons.chevron_right_rounded, size: 20),
                        ])))),
            const SizedBox(height: 20),
            Row(children: [
              Icon(Icons.visibility_off_outlined, color: context.colors.medium),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(selected ? 'Episode 5 watched' : 'Episode 5',
                      style: theme.bodyMedium)),
              Checkbox(
                  value: selected,
                  semanticLabel: 'Only episode 5',
                  onChanged: (_) => onTick()),
            ]),
          ]
        ]),
      ),
    ]);
  }
}

class EpisodePickerExample extends StatelessWidget {
  const EpisodePickerExample(
      {super.key,
      required this.season,
      required this.range,
      required this.onSeason,
      required this.onPick,
      required this.onConfirm,
      required this.onInteract});

  final int season;
  final EpisodeRange? range;
  final ValueChanged<int> onSeason, onPick;
  final VoidCallback onConfirm, onInteract;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final selection = range;
    final next = selection?.next;
    final count = selection?.changes.length ?? 0;
    final kept = switch (selection?.alreadyWatched ?? 0) {
      0 => '',
      1 => 'One episode is already marked. ',
      final n => '$n episodes are already marked. ',
    };
    final label = selection == null
        ? 'Choose an episode'
        : count == 0
            ? 'Already watched'
            : 'Mark $count ${count == 1 ? 'episode' : 'episodes'} watched';
    final confirm = FilledButton(
        onPressed: count == 0 ? null : onConfirm,
        child: Text(label, textAlign: TextAlign.center));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (selection == null)
        GuideInstruction('Where did you get to?',
            'Choose the last episode you finished. Try season $season, episode 5.')
      else
        GuideInstruction(
            'Check the range',
            count == 0
                ? 'Try a later episode to add more.'
                : 'Check which episodes are included, then tap “$label”.'),
      DropdownButtonFormField<int>(
        initialValue: season,
        isExpanded: true,
        itemHeight: null,
        decoration: const InputDecoration(
            labelText: 'Season', border: OutlineInputBorder()),
        items: const [
          DropdownMenuItem(value: 1, child: Text('1')),
          DropdownMenuItem(value: 2, child: Text('2'))
        ],
        onTap: onInteract,
        onChanged: (n) {
          if (n != null && n != season) onSeason(n);
        },
      ),
      const SizedBox(height: 14),
      Text('Last episode watched', style: theme.titleMedium),
      const SizedBox(height: 8),
      LayoutBuilder(builder: (context, box) {
        final min =
            math.max(48.0, MediaQuery.textScalerOf(context).scale(16) * 3.0);
        final columns = ((box.maxWidth + 8) / (min + 8)).floor().clamp(1, 6);
        final width = (box.maxWidth - 8 * (columns - 1)) / columns;
        return Wrap(spacing: 8, runSpacing: 8, children: [
          for (int i = 1; i <= EpisodePractice.lengths[season - 1]; i++)
            SizedBox(width: width, child: _episode(context, i)),
        ]);
      }),
      if (selection != null) ...[
        const SizedBox(height: 18),
        Row(children: [
          Icon(Icons.done_all_rounded, color: context.colors.primaryText),
          const SizedBox(width: 10),
          Expanded(
              child: Text(selection.description,
                  style:
                      theme.bodyMedium?.copyWith(fontWeight: FontWeight.w700))),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Icon(Icons.arrow_forward_rounded, color: context.colors.secondary),
          const SizedBox(width: 10),
          Expanded(
              child: Text(
                  next == null
                      ? 'All released episodes watched'
                      : 'Up next · S${next.seasonNumber} E${next.episodeNumber}',
                  style: theme.bodyMedium)),
        ]),
        const SizedBox(height: 12),
        Text(
            '${kept}Your dates and ratings stay the same. New watches will be undated.',
            style: theme.bodyMedium?.copyWith(color: context.colors.light)),
      ],
      const SizedBox(height: 18),
      if (count == 0) confirm else GuideTarget(child: confirm),
    ]);
  }

  Widget _episode(BuildContext context, int number) {
    final selected = range?.end.episodeNumber == number;
    final button = Semantics(
        selected: selected,
        child: FilledButton(
            style: FilledButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
                foregroundColor:
                    selected ? Colors.white : context.colors.textPrimary,
                backgroundColor: selected
                    ? context.colors.primary
                    : context.colors.surfaceElevated),
            onPressed: () => onPick(number),
            child: Text('$number',
                semanticsLabel: 'Episode $number',
                style: TextStyle(
                    decoration: selected ? TextDecoration.underline : null,
                    decorationColor: Colors.white))));
    return number == 5 && range == null ? GuideTarget(child: button) : button;
  }
}
