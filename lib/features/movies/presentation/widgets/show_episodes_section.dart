import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_episode_card.dart';
import 'package:flixie_app/core/widgets/flixie_section_header.dart';
import 'package:flutter/material.dart';

import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/skeleton.dart';

class ShowEpisodesSection extends StatelessWidget {
  const ShowEpisodesSection(
      {super.key,
      required this.show,
      required this.selectedSeason,
      required this.updatingSeasons,
      required this.updatingEpisodes,
      required this.hideSpoilers,
      required this.savingSpoilers,
      required this.loading,
      required this.loaded,
      required this.failed,
      required this.onRetry,
      required this.onSeasonSelected,
      required this.onSpoilersChanged,
      required this.onSeasonWatched,
      required this.onEpisodeWatched,
      this.seasonFailed = false,
      this.onCatchUp,
      this.undoTick,
      this.updatingRange = false,
      this.onMessage,
      required this.onOpenEpisode});
  final VoidCallback? onCatchUp;
  final VoidCallback? undoTick;
  final bool seasonFailed;
  final bool updatingRange;
  final TvShow show;
  final int? selectedSeason;
  final Set<int> updatingSeasons;
  final Set<int> updatingEpisodes;
  final bool hideSpoilers;
  final bool savingSpoilers;
  final bool loading;
  final bool loaded;
  final bool failed;
  final VoidCallback onRetry;
  final ValueChanged<int> onSeasonSelected;
  final ValueChanged<bool> onSpoilersChanged;
  final void Function(TvSeason, bool) onSeasonWatched;
  final void Function(TvEpisode, bool) onEpisodeWatched;
  final ValueChanged<TvEpisode> onOpenEpisode;
  final ValueChanged<TvEpisode>? onMessage;
  @override
  Widget build(BuildContext context) {
    final show = this.show;
    if (!loaded && (loading || failed)) {
      return ShowEpisodeLoadingState(loading: loading, onRetry: onRetry);
    }
    if (show.seasons.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
            'Episode details are not available yet. Pull down to refresh.',
            style: TextStyle(color: context.colors.light)),
      );
    }
    final seasonNumber = selectedSeason ?? show.seasons.first.seasonNumber;
    final selected =
        show.seasons.where((s) => s.seasonNumber == seasonNumber).firstOrNull ??
            show.seasons.first;
    final episodes = show.episodesForSeason(selected.seasonNumber);
    final progress = TvShowEpisodeProgress(show);
    final nextEpisodeId = progress.nextReleased?.id;
    final released = episodes.where(progress.isReleased).toList();
    final complete =
        released.isNotEmpty && released.every((episode) => episode.watched);
    final busy =
        updatingRange || updatingSeasons.contains(selected.seasonNumber);
    final canCatchUp = show.supportsEpisodeCatchUp && onCatchUp != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _SeasonChoices(
          seasons: show.seasons,
          selected: selected.seasonNumber,
          onSelected: updatingRange ? null : onSeasonSelected),
      const SizedBox(height: 12),
      SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: const Text('Hide spoilers'),
        value: hideSpoilers,
        onChanged: savingSpoilers ? null : onSpoilersChanged,
      ),
      if (canCatchUp) ...[
        const SizedBox(height: 8),
        Material(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(12),
          child: ListTile(
            key: const ValueKey('show-episode-catch-up'),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            leading: updatingRange
                ? const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(Icons.done_all_rounded,
                    color: context.colors.primaryText, size: 26),
            title: Text(
                updatingRange ? 'Saving progress…' : 'Mark watched up to…',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            subtitle: Text('Includes earlier seasons',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: context.colors.light)),
            trailing: const Icon(Icons.chevron_right_rounded),
            enabled: !loading &&
                !failed &&
                !updatingRange &&
                updatingSeasons.isEmpty &&
                updatingEpisodes.isEmpty,
            onTap: onCatchUp,
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (selected.episodesPending) ...[
        if (seasonFailed)
          Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Text('Season ${selected.seasonNumber} couldn’t load.'),
                TextButton.icon(
                    key: const ValueKey('retry-show-season'),
                    onPressed: () => onSeasonSelected(selected.seasonNumber),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry')),
              ])
        else
          Semantics(
              liveRegion: true,
              child: Text('Loading season ${selected.seasonNumber}…')),
      ] else ...[
        Row(
          children: [
            Expanded(
              flex: canCatchUp ? 3 : 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FlixieSectionHeader(
                      title: selected.seasonNumber == 0
                          ? 'Specials'
                          : 'Season ${selected.seasonNumber}'),
                  Text(
                      DateTime.tryParse(selected.airDate ?? '') == null
                          ? 'Release date to be announced'
                          : 'Premiere · ${MaterialLocalizations.of(context).formatFullDate(DateTime.parse(selected.airDate!))}',
                      style:
                          TextStyle(color: context.colors.light, fontSize: 12)),
                  const SizedBox(height: 4),
                  Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      children: [
                        Text(
                            '${selected.watchedEpisodeCount} of ${selected.resolvedEpisodeCount} watched',
                            style: TextStyle(
                                color: context.colors.light, fontSize: 12)),
                        if (canCatchUp)
                          Visibility(
                              visible: undoTick != null,
                              maintainSize: true,
                              maintainAnimation: true,
                              maintainState: true,
                              child: TextButton(
                                  style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: const Size(48, 48)),
                                  onPressed: undoTick,
                                  child: const Text('Undo'))),
                      ]),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Flexible(
              flex: canCatchUp ? 2 : 1,
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  style: TextButton.styleFrom(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  onPressed: busy || released.isEmpty
                      ? null
                      : () => onSeasonWatched(selected, !complete),
                  child: Text(
                      busy
                          ? 'Saving…'
                          : complete
                              ? 'Mark season\nunwatched'
                              : 'Mark season\nwatched',
                      textAlign: TextAlign.right),
                ),
              ),
            ),
          ],
        ),
        Divider(color: context.colors.tabBarBorder),
        if (episodes.isEmpty)
          Text('No episodes available yet.',
              style: TextStyle(color: context.colors.light)),
        for (final episode in episodes)
          ShowEpisodeCard(
              key: ValueKey(episode.id),
              isNext: nextEpisodeId == episode.id,
              hideSpoilers: hideSpoilers && !episode.watched,
              episode: episode,
              isUpdating: busy || updatingEpisodes.contains(episode.id),
              showDivider: episode.id != episodes.last.id,
              onOpen: () => onOpenEpisode(episode),
              onMessage: onMessage != null &&
                      episode.seasonNumber > 0 &&
                      episode.watched
                  ? () => onMessage!(episode)
                  : null,
              onToggleWatched: () =>
                  onEpisodeWatched(episode, !episode.watched)),
      ],
    ]);
  }
}

class _SeasonChoices extends StatefulWidget {
  const _SeasonChoices(
      {required this.seasons,
      required this.selected,
      required this.onSelected});

  final List<TvSeason> seasons;
  final int selected;
  final ValueChanged<int>? onSelected;

  @override
  State<_SeasonChoices> createState() => _SeasonChoicesState();
}

class _SeasonChoicesState extends State<_SeasonChoices> {
  final _selected = GlobalKey();

  @override
  void initState() {
    super.initState();
    _revealSelection();
  }

  @override
  void didUpdateWidget(_SeasonChoices oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected != oldWidget.selected) _revealSelection();
  }

  // A jump from season 1 to 22 should reveal the chip without scrolling
  // the surrounding show page away from the episode list.
  void _revealSelection() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _selected.currentContext;
      if (target == null || !mounted) return;
      Scrollable.of(target, axis: Axis.horizontal)
          .position
          .ensureVisible(target.findRenderObject()!, alignment: .5);
    });
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final season in widget.seasons)
            Padding(
              key: widget.selected == season.seasonNumber ? _selected : null,
              padding: const EdgeInsets.only(right: 8),
              child: FlixiePill.choice(
                label: Text(season.seasonNumber == 0
                    ? 'Specials'
                    : 'Season ${season.seasonNumber}'),
                selected: widget.selected == season.seasonNumber,
                showCheckmark: false,
                onSelected: widget.onSelected == null
                    ? null
                    : (_) => widget.onSelected!(season.seasonNumber),
              ),
            ),
        ]),
      );
}

class ShowEpisodeLoadingState extends StatelessWidget {
  const ShowEpisodeLoadingState(
      {super.key, required this.loading, required this.onRetry});
  final bool loading;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const ContentPlaceholder(
          label: 'Loading episodes and progress', rows: 2);
    }
    return Row(children: [
      const Expanded(child: Text('Episodes and progress couldn’t load.')),
      TextButton(onPressed: onRetry, child: const Text('Retry')),
    ]);
  }
}
