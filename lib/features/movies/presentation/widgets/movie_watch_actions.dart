import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flutter/material.dart';

import 'movie_detail_loading_sections.dart';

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
    this.loading = false,
    this.onRetry,
  });

  final List<MovieWatchEntry> entries;
  final String Function(String?) formatDate;
  final VoidCallback onHistory;
  final VoidCallback? onLog, onWatchlist, onRetry;
  final ValueChanged<MovieWatchEntry>? onRate;
  final bool saved, saving, loading;

  @override
  Widget build(BuildContext context) {
    final watched = entries.isNotEmpty;
    final style = FilledButton.styleFrom(
      minimumSize: const Size(0, 52),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: Theme.of(context)
          .textTheme
          .labelLarge
          ?.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
    );
    final watchlist = Semantics(
      toggled: saved,
      hint: saved ? 'Remove from watchlist' : 'Add to watchlist',
      child: OutlinedButton.icon(
        style: style,
        onPressed: saving ? null : onWatchlist,
        icon: saving
            ? const SizedBox.square(
                dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(
                saved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                color: context.colors.warning,
                size: 20),
        label: Text(saved ? 'Saved' : 'Watchlist'),
      ),
    );

    if (loading || onRetry != null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (loading)
          const MovieWatchEntrySkeleton()
        else
          TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry watch history')),
        const SizedBox(height: 10),
        watchlist,
      ]);
    }

    final log = FilledButton.icon(
      style: style,
      onPressed: onLog,
      icon: Icon(watched ? Icons.replay_rounded : Icons.star_rounded, size: 21),
      label: Text(watched ? 'Log again' : 'Rate & log'),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (watched) ...[
        _history(context),
        const SizedBox(height: 14),
      ],
      LayoutBuilder(builder: (context, constraints) {
        final labelSize = MediaQuery.textScalerOf(context).scale(15);
        if (constraints.maxWidth < 116 + labelSize * 11) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [log, const SizedBox(height: 10), watchlist]);
        }
        return Row(children: [
          Expanded(flex: 10, child: log),
          const SizedBox(width: 10),
          Expanded(flex: 9, child: watchlist),
        ]);
      }),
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
    final detail =
        TextStyle(color: context.colors.light, fontSize: 12, height: 1.4);
    final rated = latest.rating != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Semantics(
        button: true,
        hint: 'View watch history',
        child: InkWell(
          onTap: onHistory,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              CircleAvatar(
                radius: 18,
                backgroundColor:
                    context.colors.secondary.withValues(alpha: .14),
                child: Icon(Icons.history_rounded,
                    color: context.colors.secondary, size: 21),
              ),
              const SizedBox(width: 11),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(count,
                        style: TextStyle(
                            color: context.colors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                        latest.watchedAt == null
                            ? 'Watch date not saved'
                            : 'Last watched ${formatDate(latest.watchedAt)}',
                        style: detail),
                    if (rated || previous != null) ...[
                      const SizedBox(height: 5),
                      Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(rated ? 'Your rating' : 'Previous rating',
                                style: detail.copyWith(
                                    fontWeight: FontWeight.w600)),
                            if (previous != null)
                              Text('${previous.rating!.toStringAsFixed(0)}/10',
                                  style: detail),
                            if (rated)
                              Row(mainAxisSize: MainAxisSize.min, children: [
                                if (previous != null) ...[
                                  Icon(Icons.arrow_forward_rounded,
                                      size: 15,
                                      color: context.colors.light,
                                      semanticLabel: 'to'),
                                  const SizedBox(width: 6),
                                ],
                                Icon(Icons.star_rounded,
                                    size: 16, color: context.colors.warning),
                                const SizedBox(width: 3),
                                Flexible(
                                    child: Text(
                                        '${latest.rating!.toStringAsFixed(0)}/10',
                                        style: TextStyle(
                                            color: context.colors.warning,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800))),
                              ]),
                          ]),
                    ],
                    if (latest.recommended != null) ...[
                      const SizedBox(height: 4),
                      Text(
                          latest.recommended!
                              ? 'Recommended'
                              : 'Wouldn’t recommend',
                          style: detail),
                    ],
                  ])),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded,
                  size: 20, color: context.colors.light),
            ]),
          ),
        ),
      ),
      if (!rated)
        Padding(
            padding: const EdgeInsets.only(left: 35),
            child: TextButton.icon(
                onPressed: onRate == null ? null : () => onRate!(latest),
                icon: const Icon(Icons.star_border_rounded, size: 18),
                label:
                    Text(entries.length == 1 ? 'Add rating' : 'Rate latest'))),
    ]);
  }
}
