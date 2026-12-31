import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flutter/material.dart';

import 'media_watch_buttons.dart';

/// The primary action always creates a watch. Editing belongs to the history.
class MovieWatchActions extends StatelessWidget {
  const MovieWatchActions({
    super.key,
    required this.entries,
    required this.formatDate,
    required this.onHistory,
    required this.onLog,
    required this.onRate,
    required this.saved,
    required this.saving,
    required this.onWatchlist,
    this.knownWatched = false,
    this.loading = false,
    this.onRetry,
  });

  final List<MovieWatchEntry> entries;
  final String Function(String?) formatDate;
  final VoidCallback onHistory;
  final VoidCallback? onLog, onWatchlist, onRetry;
  final ValueChanged<MovieWatchEntry>? onRate;
  final bool saved, saving, loading, knownWatched;

  @override
  Widget build(BuildContext context) {
    final watched = entries.isNotEmpty || knownWatched;
    final label = watched
        ? 'Log again'
        : loading || onRetry != null
            ? 'Log watch'
            : 'Rate & log';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (entries.isNotEmpty)
        _history(context)
      else if (loading && watched)
        SizedBox(
            height: 48,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Loading watch history…',
                  style: Theme.of(context).textTheme.bodyMedium),
            )),
      if (onRetry != null)
        TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry watch history')),
      if (watched || onRetry != null) const SizedBox(height: 10),
      MediaWatchButtons(
          label: label,
          icon: watched ? Icons.replay_rounded : Icons.star_rounded,
          onPressed: onLog,
          saved: saved,
          saving: saving,
          onWatchlist: onWatchlist),
    ]);
  }

  Widget _history(BuildContext context) {
    final latest = entries.first;
    final previous = entries.skip(1).where((e) => e.rating != null).firstOrNull;
    final count = switch (entries.length) {
      1 => 'Watched once',
      2 => 'Watched twice',
      final n => 'Watched $n times',
    };
    final colors = context.colors;
    final detail = TextStyle(color: colors.light, fontSize: 12, height: 1.4);
    final rated = latest.rating != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Semantics(
        button: true,
        hint: 'View watch history',
        child: InkWell(
          onTap: onHistory,
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(children: [
              Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(count,
                          style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w700)),
                      if (rated || previous != null)
                        Wrap(
                          spacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (!rated) Text('Previous rating', style: detail),
                            if (previous != null)
                              Text('${previous.rating!.toStringAsFixed(0)}/10',
                                  style: detail),
                            if (rated) ...[
                              if (previous != null)
                                Icon(Icons.arrow_forward_rounded,
                                    size: 15,
                                    color: colors.light,
                                    semanticLabel: 'to'),
                              Row(mainAxisSize: MainAxisSize.min, children: [
                                Icon(Icons.star_rounded,
                                    size: 16,
                                    color: colors.warning,
                                    semanticLabel: 'Your rating'),
                                const SizedBox(width: 3),
                                Flexible(
                                    child: Text(
                                        '${latest.rating!.toStringAsFixed(0)}/10',
                                        style: TextStyle(
                                            color: colors.warning,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800))),
                              ]),
                            ],
                          ],
                        ),
                    ],
                  ),
                  Wrap(
                    spacing: 12,
                    runSpacing: 2,
                    children: [
                      Text(
                          latest.watchedAt == null
                              ? 'Watch date not saved'
                              : 'Last watched ${formatDate(latest.watchedAt)}',
                          style: detail),
                      if (latest.recommended != null)
                        Text(
                            latest.recommended!
                                ? 'Recommended'
                                : 'Wouldn’t recommend',
                            style: detail),
                    ],
                  ),
                ],
              )),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, size: 20, color: colors.light),
            ]),
          ),
        ),
      ),
      if (!rated)
        TextButton.icon(
            onPressed: onRate == null ? null : () => onRate!(latest),
            icon: const Icon(Icons.star_border_rounded, size: 18),
            label: Text(entries.length == 1 ? 'Add rating' : 'Rate latest')),
    ]);
  }
}
