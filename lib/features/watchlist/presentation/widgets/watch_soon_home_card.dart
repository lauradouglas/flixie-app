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
              width: 96,
              height: 144,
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

  Widget _details(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
                child: Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(Icons.bookmark_added_outlined,
                    size: 16, color: context.colors.primaryText),
                Text('Watch soon',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 12, color: context.colors.primaryText)),
              ],
            )),
            IconButton(
              tooltip: 'Watch soon options for ${movie.title}',
              onPressed: busy ? null : () => _options(context),
              icon: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.more_horiz, size: 20),
              color: context.colors.light,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              padding: const EdgeInsets.all(8),
            ),
          ]),
          const SizedBox(height: 6),
          InkWell(
            onTap: onOpen,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(movie.title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: 22, fontWeight: FontWeight.w700)),
                  if (movie.releaseDate?.isNotEmpty == true) ...[
                    const SizedBox(height: 4),
                    Text(movie.releaseDate!.split('-').first,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          availability ??
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.live_tv_outlined,
                    size: 17, color: context.colors.light),
                const SizedBox(width: 6),
                Expanded(
                    child: Text('See where to watch',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 13, color: context.colors.light))),
              ]),
        ],
      );

  Widget _actions(BuildContext context, double width, double scale) {
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    final textStyle =
        Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 14);
    final watch = FilledButton.icon(
      onPressed: onOpen,
      style: FilledButton.styleFrom(
          textStyle: textStyle,
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          shape: shape),
      icon: const Icon(Icons.live_tv_outlined, size: 18),
      label: const Text('Watch options'),
    );
    if (onLog == null) return watch;
    final log = OutlinedButton.icon(
      onPressed: onLog,
      style: OutlinedButton.styleFrom(
          textStyle: textStyle,
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          side: BorderSide(color: context.colors.tabBarBorder),
          shape: shape),
      icon: const Icon(Icons.check, size: 18),
      label: const Text('Log watch'),
    );
    if ((width - 10) / 2 < 150 * scale) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        watch,
        const SizedBox(height: 10),
        log,
      ]);
    }
    return Row(children: [
      Expanded(child: watch),
      const SizedBox(width: 10),
      Expanded(child: log),
    ]);
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
        key: ValueKey('watch-soon-card-${movie.id}'),
        decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(18)),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: LayoutBuilder(builder: (context, box) {
              final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
              final stacked = (box.maxWidth - 112) / scale < 132;
              final poster = _poster(context), details = _details(context);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (stacked) ...[
                    Align(alignment: Alignment.centerLeft, child: poster),
                    const SizedBox(height: 12),
                    details,
                  ] else
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          poster,
                          const SizedBox(width: 16),
                          Expanded(child: details),
                        ]),
                  const SizedBox(height: 16),
                  _actions(context, box.maxWidth, scale),
                ],
              );
            }),
          ),
        ),
      );
}
