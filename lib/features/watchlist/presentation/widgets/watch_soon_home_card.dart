import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

/// Home's single explicit priority, with full artwork and compact watch actions.
class WatchSoonHomeCard extends StatelessWidget {
  const WatchSoonHomeCard({
    super.key,
    required this.movie,
    required this.onOpen,
    required this.onRemove,
    this.onLog,
    this.availability,
    this.busy = false,
    this.posterImage,
  });

  final WatchlistMovieDetails movie;
  final VoidCallback onOpen, onRemove;
  final VoidCallback? onLog;
  final Widget? availability;
  final bool busy;
  final ImageProvider<Object>? posterImage;

  Future<void> _options(BuildContext context) => showFlixiePromptSheet<void>(
        context: context,
        builder: (sheetContext) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(movie.title,
                style: Theme.of(sheetContext).textTheme.titleLarge),
            const SizedBox(height: 12),
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.live_tv_outlined),
                title: const Text('Watch options'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onOpen();
                }),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.bookmark_remove_outlined,
                  color: sheetContext.colors.primaryText),
              title: const Text('Remove from Watch soon'),
              subtitle: const Text('The film stays in your watchlist.'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                onRemove();
              },
            ),
          ],
        ),
      );

  Widget _poster(BuildContext context) {
    final path = movie.posterPath;
    final fallback = ColoredBox(
      color: context.colors.surfaceElevated,
      child: Center(
          child: Icon(Icons.local_movies_outlined,
              size: 32, color: context.colors.light)),
    );
    return Semantics(
      label: 'View ${movie.title}',
      button: true,
      child: InkWell(
        key: ValueKey('watch-soon-poster-${movie.id}'),
        onTap: onOpen,
        borderRadius: BorderRadius.circular(7),
        child: ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: SizedBox(
              width: 88,
              height: 132,
              child: posterImage != null
                  ? Image(image: posterImage!, fit: BoxFit.contain)
                  : path == null || path.isEmpty
                      ? fallback
                      : CachedNetworkImage(
                          imageUrl: path.startsWith('http')
                              ? path
                              : 'https://image.tmdb.org/t/p/w342$path',
                          fit: BoxFit.contain,
                          placeholder: (_, __) => fallback,
                          errorWidget: (_, __, ___) => fallback),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
      key: ValueKey('watch-soon-card-${movie.id}'),
      builder: (context, box) {
        final poster = _poster(context);
        final details =
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          InkWell(
              onTap: onOpen,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(movie.title,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    if (movie.releaseDate?.isNotEmpty == true) ...[
                      const SizedBox(height: 4),
                      Text(movie.releaseDate!.split('-').first,
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ])),
          if (availability != null) ...[
            const SizedBox(height: 6),
            availability!
          ],
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
                child: FilledButton.icon(
                    onPressed: onLog ?? onOpen,
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11))),
                    icon: Icon(
                        onLog == null ? Icons.live_tv_outlined : Icons.check,
                        size: 18),
                    label: Text(onLog == null ? 'Watch options' : 'Log film'))),
            const SizedBox(width: 8),
            IconButton.filledTonal(
                tooltip: 'Watch soon options for ${movie.title}',
                style: IconButton.styleFrom(
                    backgroundColor: context.colors.surfaceElevated,
                    foregroundColor: context.colors.light,
                    minimumSize: const Size(44, 44),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10))),
                onPressed: busy ? null : () => _options(context),
                icon: busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.more_horiz, size: 20)),
          ]),
        ]);
        if (box.maxWidth - 104 < MediaQuery.textScalerOf(context).scale(162)) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: poster),
                const SizedBox(height: 12),
                details
              ]);
        }
        return Row(children: [
          poster,
          const SizedBox(width: 16),
          Expanded(child: details)
        ]);
      });
}
