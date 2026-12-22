import 'dart:math' as math;

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flutter/material.dart';
import '../../models/episode_catch_up.dart';

class EpisodeCatchUpSheet extends StatefulWidget {
  const EpisodeCatchUpSheet(
      {super.key,
      required this.catalogue,
      required this.initialSeason,
      this.initialEpisodeId});
  final EpisodeCatchUp catalogue;
  final int initialSeason;
  final int? initialEpisodeId;
  @override
  State<EpisodeCatchUpSheet> createState() => _EpisodeCatchUpSheetState();
}

class _EpisodeCatchUpSheetState extends State<EpisodeCatchUpSheet> {
  late final _seasons = widget.catalogue.bySeason;
  late int _season = _seasons.containsKey(widget.initialSeason)
      ? widget.initialSeason
      : _seasons.keys.last;
  late EpisodeRange? _range = widget.initialEpisodeId == null
      ? null
      : widget.catalogue.through(widget.initialEpisodeId!);
  final _preview = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (_range != null) _revealPreview();
  }

  void _revealPreview() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _preview.currentContext;
      if (target == null || !mounted) return;
      Scrollable.ensureVisible(target,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOut);
    });
  }

  @override
  Widget build(BuildContext context) {
    final range = _range;
    final count = range?.changes.length ?? 0;
    final next = range?.next;
    final prior = range?.alreadyWatched ?? 0;
    final kept = switch (prior) {
      0 => '',
      1 => 'One episode is already marked. ',
      _ => '$prior episodes are already marked. ',
    };
    final theme = Theme.of(context).textTheme;
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
                child: Text('Mark watched up to…',
                    style: theme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800))),
            IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded)),
          ]),
          const SizedBox(height: 8),
          Text('What’s the last episode you finished?',
              style: theme.bodyMedium),
          if (widget.catalogue.incomplete) ...[
            const SizedBox(height: 8),
            Text(
                'Some episode details are missing. You can mark up to the first gap.',
                style: theme.bodyMedium?.copyWith(color: context.colors.light)),
          ],
          const SizedBox(height: 20),
          DropdownButtonFormField<int>(
            key: const ValueKey('catch-up-season'),
            initialValue: _season,
            isExpanded: true,
            itemHeight: null,
            menuMaxHeight: MediaQuery.sizeOf(context).height * .5,
            decoration: const InputDecoration(
                labelText: 'Season', border: OutlineInputBorder()),
            items: [
              for (final s in _seasons.keys)
                DropdownMenuItem(value: s, child: Text('$s'))
            ],
            onChanged: (value) {
              if (value != null && value != _season) {
                setState(() {
                  _season = value;
                  _range = null;
                });
              }
            },
          ),
          const SizedBox(height: 18),
          Text('Last episode watched', style: theme.titleSmall),
          const SizedBox(height: 8),
          LayoutBuilder(builder: (context, box) {
            final min = math.max(
                48.0, MediaQuery.textScalerOf(context).scale(16) * 3.0);
            final columns =
                ((box.maxWidth + 8) / (min + 8)).floor().clamp(1, 6);
            final width = (box.maxWidth - 8 * (columns - 1)) / columns;
            return Wrap(spacing: 8, runSpacing: 8, children: [
              for (final episode in _seasons[_season]!)
                _EpisodeNumber(
                    episode: episode,
                    selected: range?.end.id == episode.id,
                    width: width,
                    onTap: () {
                      setState(
                          () => _range = widget.catalogue.through(episode.id));
                      _revealPreview();
                    }),
            ]);
          }),
          if (range != null) ...[
            const SizedBox(height: 20),
            Semantics(
                key: _preview,
                liveRegion: true,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.done_all_rounded,
                                color: context.colors.primaryText),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Text(range.description,
                                    style: theme.titleSmall)),
                          ]),
                      if (next != null || !widget.catalogue.incomplete) ...[
                        const SizedBox(height: 10),
                        Row(children: [
                          Icon(Icons.arrow_forward_rounded,
                              color: context.colors.success),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Text(
                                  next == null
                                      ? 'All released episodes watched'
                                      : 'Up next · S${next.seasonNumber} E${next.episodeNumber}',
                                  style: theme.bodyMedium)),
                        ]),
                      ],
                    ])),
            const SizedBox(height: 14),
            Text(
                '${kept}Your dates and ratings stay the same. New watches will be undated.',
                style: theme.bodyMedium?.copyWith(color: context.colors.light)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            key: const ValueKey('confirm-episode-catch-up'),
            style: FilledButton.styleFrom(
                minimumSize: const Size(48, 52),
                padding: const EdgeInsets.all(12)),
            onPressed: count == 0 ? null : () => Navigator.pop(context, range),
            child: Text(
                range == null
                    ? 'Choose an episode'
                    : count == 0
                        ? 'Already watched'
                        : 'Mark $count ${count == 1 ? 'episode' : 'episodes'} watched',
                textAlign: TextAlign.center),
          ),
        ]);
  }
}

class _EpisodeNumber extends StatelessWidget {
  const _EpisodeNumber(
      {required this.episode,
      required this.selected,
      required this.width,
      required this.onTap});
  final TvEpisode episode;
  final bool selected;
  final double width;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => SizedBox(
      width: width,
      child: Semantics(
          selected: selected,
          child: FilledButton(
            key: ValueKey('catch-up-episode-${episode.id}'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
              minimumSize: const Size(0, 48),
              backgroundColor: selected
                  ? FlixieColors.primary
                  : context.colors.surfaceElevated,
              foregroundColor:
                  selected ? Colors.white : context.colors.textPrimary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: onTap,
            child: Text('${episode.episodeNumber}',
                semanticsLabel: 'Episode ${episode.episodeNumber}',
                style: TextStyle(
                    decoration: selected ? TextDecoration.underline : null,
                    decorationColor: Colors.white)),
          )));
}
