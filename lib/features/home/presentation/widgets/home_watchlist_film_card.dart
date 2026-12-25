import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import '../../models/home_watchlist_pick.dart';
import 'inspiration_controls.dart';

part 'home_watchlist_highlights.dart';

/// A bounded Home rail whose tallest natural card sets every card's height.
/// Keep copy and actions in normal flow; spare height belongs below the action.
class HomeWatchlistFilmRail extends StatelessWidget {
  const HomeWatchlistFilmRail({
    super.key,
    required this.picks,
    required this.onOpen,
    required this.onShowtimes,
    this.loading = false,
    this.highlights = false,
    this.posterImage,
  });

  final List<HomeWatchlistPick> picks;
  final ValueChanged<HomeWatchlistPick> onOpen, onShowtimes;
  final bool loading, highlights;
  final ImageProvider<Object>? Function(HomeWatchlistPick)? posterImage;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        if (highlights) return _WatchlistHighlights(rail: this);
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final pairWidth = (box.maxWidth - 12) / 2;
        final width = math.min(
            box.maxWidth,
            scale > 1.3
                ? math.min(280.0, math.max(pairWidth, 160 * scale))
                : math.min(220.0, pairWidth));
        // Only three prepared picks: intrinsic sizing never traverses a library.
        final items = picks.take(3).toList(growable: false);
        final pending = loading && items.isEmpty;
        return Semantics(
            label: pending ? 'Loading your watchlist' : null,
            child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: IntrinsicHeight(
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                      for (var i = 0;
                          i < (pending ? 3 : items.length);
                          i++) ...[
                        if (i > 0) const SizedBox(width: 12),
                        HomeWatchlistFilmCard(
                            key: ValueKey(pending
                                ? 'home-watchlist-loading-$i'
                                : 'home-watchlist-card-${items[i].movie.id}'),
                            width: width,
                            pick: pending ? null : items[i],
                            posterImage:
                                pending ? null : posterImage?.call(items[i]),
                            onTap: pending ? null : () => onOpen(items[i]),
                            onAvailabilityTap: !pending &&
                                    items[i].kind == HomeWatchlistKind.cinema
                                ? () => onShowtimes(items[i])
                                : null),
                      ]
                    ]))));
      });
}

/// Complete portrait artwork, compact availability and a separate watch action.
class HomeWatchlistFilmCard extends StatelessWidget {
  const HomeWatchlistFilmCard({
    super.key,
    required this.width,
    this.pick,
    this.posterImage,
    this.onTap,
    this.onAvailabilityTap,
  });

  final double width;
  final HomeWatchlistPick? pick;
  final ImageProvider<Object>? posterImage;
  final VoidCallback? onTap, onAvailabilityTap;

  static TextStyle titleStyle(BuildContext context) =>
      Theme.of(context).textTheme.bodyMedium!.copyWith(
          color: context.colors.textPrimary,
          fontWeight: FontWeight.w700,
          height: 1.35);

  static TextStyle availabilityStyle(BuildContext context) => Theme.of(context)
      .textTheme
      .bodySmall!
      .copyWith(fontSize: 12, height: 1.35, fontWeight: FontWeight.w600);

  @override
  Widget build(BuildContext context) {
    final item = pick;
    final accent = switch (item?.kind) {
      HomeWatchlistKind.cinema => context.colors.tertiaryTint,
      HomeWatchlistKind.free => context.colors.providerIncluded,
      HomeWatchlistKind.included => context.colors.primaryTint,
      null => context.colors.light,
    };
    final icon = switch (item?.kind) {
      HomeWatchlistKind.cinema => Icons.local_activity_outlined,
      HomeWatchlistKind.included ||
      HomeWatchlistKind.free =>
        Icons.play_circle_outline,
      null => Icons.search_rounded,
    };
    return SizedBox(
        width: width,
        child: Material(
            color: Colors.transparent,
            clipBehavior: Clip.antiAlias,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InkWell(
                      onTap: onTap,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                                width: width,
                                height: width * 1.5,
                                child: item == null
                                    ? SkeletonBox(
                                        width: width,
                                        height: width * 1.5,
                                        borderRadius: 0)
                                    : _Artwork(
                                        pick: item,
                                        width: width,
                                        image: posterImage)),
                            Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(12, 12, 12, 0),
                                child: item == null
                                    ? _LoadingCopy(
                                        copy: 'Title',
                                        width: width - 24,
                                        style: titleStyle(context))
                                    : Text(item.movie.title,
                                        style: titleStyle(context))),
                          ])),
                  Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                                padding: const EdgeInsets.only(top: 1),
                                child: item == null
                                    ? const SkeletonBox(width: 15, height: 15)
                                    : Icon(icon, size: 15, color: accent)),
                            const SizedBox(width: 5),
                            Expanded(
                                child: item == null
                                    ? _LoadingCopy(
                                        copy: 'Free to watch',
                                        width: width - 44,
                                        style: availabilityStyle(context))
                                    : Text(item.availabilityTitle,
                                        style: availabilityStyle(context)
                                            .copyWith(color: accent))),
                          ])),
                  Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                      child: item == null
                          ? ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 44),
                              child: Row(children: [
                                Expanded(
                                    child: _LoadingCopy(
                                        copy: 'Watch options',
                                        width: width - 46,
                                        style: availabilityStyle(context))),
                                const SizedBox(width: 6),
                                const SizedBox(width: 16, height: 16),
                              ]))
                          : Semantics(
                              button: true,
                              label: item.kind == HomeWatchlistKind.cinema
                                  ? 'Check local cinema showtimes for ${item.movie.title}'
                                  : 'Watch options for ${item.movie.title}: ${item.availabilityTitle}',
                              excludeSemantics: true,
                              child: InkWell(
                                  key: ValueKey(
                                      'home-availability-${item.movie.id}'),
                                  onTap: item.kind == HomeWatchlistKind.cinema
                                      ? onAvailabilityTap
                                      : onTap,
                                  borderRadius: BorderRadius.circular(6),
                                  child: ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(minHeight: 44),
                                      child: Row(children: [
                                        Expanded(
                                            child: Text(
                                                item.availabilityDetail ??
                                                    'Watch options',
                                                style:
                                                    availabilityStyle(context)
                                                        .copyWith(
                                                            color: context
                                                                .colors
                                                                .primaryText))),
                                        const SizedBox(width: 6),
                                        Icon(
                                            item.kind ==
                                                    HomeWatchlistKind.cinema
                                                ? Icons.north_east
                                                : Icons.arrow_forward,
                                            size: 16,
                                            color: context.colors.primaryText),
                                      ]))))),
                ])));
  }
}

/// Reserve real scaled/wrapped copy geometry without displaying sample text or
/// exposing pretend titles, availability or actions to accessibility.
class _LoadingCopy extends StatelessWidget {
  const _LoadingCopy({
    required this.copy,
    required this.width,
    required this.style,
  });
  final String copy;
  final double width;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final painter = TextPainter(
      text: TextSpan(
          text: copy, style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: Directionality.of(context),
      textScaler: scaler,
    )..layout(maxWidth: math.max(0, width));
    final height = painter.height;
    final lines = painter.computeLineMetrics().length;
    painter.dispose();
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        child: Column(children: [
          for (var line = 0; line < lines; line++)
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: SkeletonBox(
                  width: math.max(0, width) * (line == lines - 1 ? .65 : .85),
                  height: math.min(
                      height / lines, scaler.scale(style.fontSize ?? 14) * .65),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class _Artwork extends StatelessWidget {
  const _Artwork({required this.pick, required this.width, this.image});
  final HomeWatchlistPick pick;
  final double width;
  final ImageProvider<Object>? image;
  @override
  Widget build(BuildContext context) {
    final path = pick.movie.posterPath;
    final fallback = ColoredBox(
        color: context.colors.surface,
        child: Center(
            child: Icon(Icons.local_movies_outlined,
                color: context.colors.primaryTint, size: 32)));
    if (image != null) return Image(image: image!, fit: BoxFit.contain);
    if (path == null || path.isEmpty) return fallback;
    final imageSize =
        width * MediaQuery.devicePixelRatioOf(context) > 500 ? 'w780' : 'w500';
    return CachedNetworkImage(
      imageUrl: path.startsWith('http')
          ? path
          : 'https://image.tmdb.org/t/p/$imageSize$path',
      fit: BoxFit.contain,
      placeholder: (_, __) =>
          SkeletonBox(width: width, height: width * 1.5, borderRadius: 0),
      errorWidget: (_, __, ___) => fallback,
    );
  }
}
