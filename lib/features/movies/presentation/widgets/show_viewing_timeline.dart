import 'package:flixie_app/core/auth/push_notification_service.dart';
import 'package:flixie_app/core/widgets/notification_opt_in.dart';
import 'package:flixie_app/features/discovery/presentation/widgets/context_guide.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/show.dart';

/// The position and the log button use the same released-episode snapshot.
class ShowViewingTimeline extends StatelessWidget {
  const ShowViewingTimeline({
    super.key,
    required this.progress,
    required this.hideSpoilers,
    required this.onOpenEpisode,
    required this.onViewEpisodes,
  });

  final TvShowEpisodeProgress progress;
  final bool hideSpoilers;
  final ValueChanged<TvEpisode> onOpenEpisode;
  final VoidCallback onViewEpisodes;

  @override
  Widget build(BuildContext context) {
    final next = progress.nextReleased;
    final episode = next ?? progress.nextScheduled;
    final season = episode?.seasonNumber;
    final released =
        progress.releasedEpisodes.where((e) => e.seasonNumber == season);
    final count = season == null ? progress.releasedCount : released.length;
    final watched = season == null
        ? progress.watchedCount
        : released.where((e) => e.watched).length;
    // Bulk saves can share a date and older imports may not have one.
    // Use dates for the return cue, episode order for the last position.
    TvEpisode? last;
    DateTime? latest;
    for (final e in progress.loggedEpisodes) {
      if (last == null ||
          e.seasonNumber > last.seasonNumber ||
          (e.seasonNumber == last.seasonNumber &&
              e.episodeNumber > last.episodeNumber)) {
        last = e;
      }
      final date = e.watchedAt;
      if (date != null &&
          !date.isAfter(progress.now) &&
          (latest == null || date.isAfter(latest))) {
        latest = date;
      }
    }
    final returning = next != null &&
        latest != null &&
        progress.now.difference(latest) >= const Duration(days: 90);
    String position(TvEpisode e) =>
        'Season ${e.seasonNumber} · Episode ${e.episodeNumber}';
    final showCount = count > 0 && (episode != null || progress.isCaughtUp);
    final runtime = episode?.runtime;
    final meta = [
      if (showCount)
        '$watched of $count watched${season != null && runtime == null ? ' this season' : ''}',
      if (runtime != null && runtime > 0) '$runtime min',
    ];
    final detail =
        TextStyle(color: context.colors.light, fontSize: 13, height: 1.4);
    final summary = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        if (returning) Text('Your place, saved', style: detail),
        Text(next == null ? progress.nextLabel : position(next),
            style: TextStyle(
                color: context.colors.textPrimary,
                fontSize: 16,
                height: 1.3,
                fontWeight: FontWeight.w800)),
        if (next == null && last != null)
          Text('Last watched · ${position(last)}', style: detail),
        if (episode != null && next == null)
          Text(
              '${position(episode)}${episode.airDate == null ? '' : ' · Expected ${episode.airDate}'}',
              style: detail),
        if (episode != null &&
            (!hideSpoilers || episode.watched) &&
            episode.name.isNotEmpty)
          Text(episode.name,
              style: TextStyle(
                  color: context.colors.light, fontSize: 14, height: 1.5)),
        if (meta.isNotEmpty) Text(meta.join(' · '), style: detail),
        if (returning)
          Text(
              'Your last episode was logged on ${latest.day}/${latest.month}/${latest.year}.',
              style: detail),
      ],
    );
    final info = episode == null
        ? summary
        : Semantics(
            button: true,
            label: next == null
                ? null
                : progress.hasStarted
                    ? 'Continue watching'
                    : 'Start watching',
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => onOpenEpisode(episode),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Align(alignment: Alignment.centerLeft, child: summary),
              ),
            ),
          );
    final episodes = TextButton.icon(
      key: const ValueKey('show-view-episodes'),
      style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          minimumSize: const Size(48, 48),
          textStyle: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(fontSize: 14, fontWeight: FontWeight.w700)),
      onPressed: onViewEpisodes,
      iconAlignment: IconAlignment.end,
      icon: const Icon(Icons.chevron_right_rounded, size: 19),
      label: Text(returning ? 'Check my place' : 'Episodes'),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LayoutBuilder(builder: (context, constraints) {
        if (constraints.maxWidth <
            MediaQuery.textScalerOf(context).scale(14) *
                (returning ? 25 : 20)) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [info, episodes]);
        }
        return Row(children: [
          Expanded(child: info),
          const SizedBox(width: 8),
          episodes
        ]);
      }),
      if (showCount) ...[
        const SizedBox(height: 10),
        LinearProgressIndicator(
          key: const ValueKey('show-episode-progress'),
          value: watched / count,
          minHeight: 5,
          color: context.colors.primaryText,
          backgroundColor: context.colors.surfaceElevated,
          borderRadius: BorderRadius.circular(5),
          semanticsLabel:
              season == null ? 'Show progress' : 'Season $season progress',
        ),
      ],
    ]);
  }
}

class ShowEpisodeOptions extends StatelessWidget {
  const ShowEpisodeOptions({
    super.key,
    required this.showId,
    required this.onViewEpisodes,
    this.reminderEnabled,
    this.savingReminder = false,
    this.reminderFailed = false,
    this.onToggleReminder,
  });
  final int showId;
  final VoidCallback onViewEpisodes;
  final bool? reminderEnabled;
  final bool savingReminder, reminderFailed;
  final VoidCallback? onToggleReminder;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
        if (reminderEnabled case final bool enabled)
          Semantics(
            toggled: enabled,
            child: TextButton.icon(
              key: const ValueKey('show-episode-reminder'),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: savingReminder ? null : onToggleReminder,
              icon: savingReminder
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, semanticsLabel: 'Saving reminder'))
                  : Icon(
                      enabled
                          ? Icons.notifications_active_rounded
                          : Icons.notifications_none_rounded,
                      size: 20),
              label: Text(enabled ? 'Reminders on' : 'Remind me'),
            ),
          ),
        ContextGuideButton(guide: ContextGuide.tv, onStart: onViewEpisodes),
      ]),
      if (reminderFailed)
        Semantics(
            liveRegion: true,
            child: Text(
                'Couldn’t confirm your reminder. Tap the bell to try again.',
                style: TextStyle(color: context.colors.danger))),
      if (reminderEnabled == true) ...[
        const SizedBox(height: 8),
        Text('We check daily for new episodes. Tap the bell to stop reminders.',
            style: TextStyle(color: context.colors.light)),
        NotificationOptIn(
            key: ValueKey('episode-push-$showId'),
            check: () => PushNotificationService.needsPermissionChoice(
                includeDenied: true),
            message:
                'Reminders go to your Flixie inbox. Turn on phone notifications to get them when Flixie is closed.'),
      ],
    ]);
  }
}
