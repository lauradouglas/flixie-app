import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';

class WatchHistoryCard extends StatelessWidget {
  const WatchHistoryCard({
    super.key,
    required this.title,
    this.posterPath,
    this.rating,
    this.reviewed = false,
    this.watchCount,
    required this.formattedDate,
    required this.onTap,
    this.onLogAgain,
    this.onEditEntry,
    this.onWriteReview,
    this.onCompare,
    this.compact = false,
    this.dateLabel = 'Watched',
  });

  final String title;
  final bool compact;
  final String dateLabel;
  final String? posterPath;
  final double? rating;
  final bool reviewed;
  final int? watchCount;
  final String formattedDate;
  final VoidCallback onTap;
  final VoidCallback? onLogAgain;
  final VoidCallback? onEditEntry;
  final VoidCallback? onWriteReview;
  final VoidCallback? onCompare;

  @override
  Widget build(BuildContext context) {
    final posterUrl = posterPath != null
        ? (posterPath!.startsWith('http')
            ? posterPath
            : 'https://image.tmdb.org/t/p/w500$posterPath')
        : null;

    if (compact) return _compactRow(context, posterUrl);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: context.colors.tabBarBackgroundFocused,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    posterUrl != null
                        ? CachedNetworkImage(
                            imageUrl: posterUrl,
                            fit: BoxFit.contain,
                            placeholder: (_, __) => _PosterFallback(),
                            errorWidget: (_, __, ___) => _PosterFallback(),
                          )
                        : _PosterFallback(),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: _actions(context),
                    ),
                    Positioned(
                      left: 7,
                      bottom: 7,
                      child: FlixiePill.label(
                          label: Text(watchCount == null
                              ? 'Watched'
                              : '$watchCount× watched')),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              height: 102,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 38,
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          height: 1.24,
                        ),
                      ),
                    ),
                    if (formattedDate.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.check_circle,
                              size: 12, color: context.colors.success),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              formattedDate,
                              style: TextStyle(
                                color: context.colors.medium,
                                fontSize: 11,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (rating != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Your rating: ${rating!.toStringAsFixed(1)}/10${reviewed ? ' • Reviewed' : ''}',
                        style: TextStyle(
                          color: context.colors.tertiary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ] else if (reviewed) ...[
                      const SizedBox(height: 4),
                      const Text(
                        'Review added',
                        style: TextStyle(
                          color: FlixieColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _compactRow(BuildContext context, String? posterUrl) {
    final body = Theme.of(context).textTheme.bodyMedium;
    final secondary = body?.copyWith(color: context.colors.light);
    final date = formattedDate.isEmpty
        ? dateLabel == 'Watched'
            ? 'Date unsure'
            : 'Added date unknown'
        : dateLabel == 'Watched'
            ? formattedDate
            : '$dateLabel $formattedDate';
    final repeated = watchCount != null && watchCount! > 1;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 62,
          child: AspectRatio(
            aspectRatio: 2 / 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: posterUrl == null
                  ? _PosterFallback()
                  : CachedNetworkImage(
                      imageUrl: posterUrl,
                      fit: BoxFit.contain,
                      placeholder: (_, __) => _PosterFallback(),
                      errorWidget: (_, __, ___) => _PosterFallback()),
            ),
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(date, style: secondary),
                      ]),
                ),
              ),
              _actions(context),
            ]),
            Wrap(
              spacing: 12,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (rating == null)
                  Text('No rating', style: secondary)
                else
                  Semantics(
                    label:
                        'Your rating: ${rating!.toStringAsFixed(1)} out of 10',
                    excludeSemantics: true,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.star_border_rounded,
                          size: 15, color: context.colors.primaryText),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '${rating!.toStringAsFixed(1)}/10',
                          style:
                              body?.copyWith(color: context.colors.primaryText),
                        ),
                      ),
                    ]),
                  ),
                if (repeated && onCompare != null)
                  TextButton.icon(
                    onPressed: onCompare,
                    icon: const Icon(Icons.history_rounded, size: 16),
                    label: Text('$watchCount watches'),
                    style: TextButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        textStyle: body?.copyWith(fontWeight: FontWeight.w600)),
                  )
                else if (repeated)
                  Text('$watchCount watches', style: secondary),
                if (reviewed) Text('Reviewed', style: secondary),
              ],
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _actions(BuildContext context) => PopupMenuButton<String>(
        tooltip: 'Actions for $title',
        color: context.colors.surfaceElevated,
        onSelected: (value) {
          if (value == 'open') onTap();
          if (value == 'log') onLogAgain?.call();
          if (value == 'edit') onEditEntry?.call();
          if (value == 'review') onWriteReview?.call();
          if (value == 'compare') onCompare?.call();
        },
        itemBuilder: (_) => [
          if (onCompare != null)
            const PopupMenuItem(value: 'compare', child: Text('Then & now')),
          if (onLogAgain == null)
            const PopupMenuItem(
                value: 'open', child: Text('View show details')),
          if (onLogAgain != null)
            const PopupMenuItem(
              value: 'log',
              child: Text('Log another watch'),
            ),
          if (onEditEntry != null)
            const PopupMenuItem(
              value: 'edit',
              child: Text('Edit latest entry'),
            ),
          if (onWriteReview != null)
            const PopupMenuItem(
              value: 'review',
              child: Text('Write a review'),
            ),
        ],
        child: SizedBox(
          width: compact ? 48 : 44,
          height: compact ? 48 : 44,
          child: Center(
              child: compact
                  ? Icon(Icons.more_horiz,
                      color: context.colors.light, size: 20)
                  : Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.85),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.more_horiz,
                          color: Colors.white, size: 24),
                    )),
        ),
      );
}

class _PosterFallback extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF1E2D40),
      child: Center(
        child: Icon(Icons.movie_outlined, color: context.colors.medium),
      ),
    );
  }
}
