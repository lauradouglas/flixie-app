import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/models/movie_short.dart';
import '../models/home_image_urls.dart';
import 'content_sized_carousel.dart';
import 'home_recommendation_context.dart';
import 'inspiration_controls.dart';

part 'home_for_you_shelf.dart';

/// The bounded Home preview. Only painted, selected cards receive exposure keys.
class HomeForYouCarousel extends StatefulWidget {
  const HomeForYouCarousel({
    super.key,
    required this.movies,
    required this.onOpen,
    required this.onSave,
    required this.onSeen,
    required this.onNotInterested,
    this.onMore,
    this.onPageChanged,
    this.onTune,
    this.loading = false,
    this.savedIds = const {},
    this.pendingIds = const {},
    this.watchedIds = const {},
    this.cardKeys = const [],
    this.posterImage,
  });
  final List<MovieShort> movies;
  final void Function(MovieShort movie, int index) onOpen, onSeen;
  final ValueChanged<MovieShort> onSave, onNotInterested;
  final void Function(MovieShort movie, int index)? onMore;
  final ValueChanged<int>? onPageChanged;
  final VoidCallback? onTune;
  final bool loading;
  final Set<int> savedIds, pendingIds, watchedIds;
  final List<GlobalKey> cardKeys;
  final ImageProvider<Object>? Function(MovieShort)? posterImage;
  @override
  State<HomeForYouCarousel> createState() => _HomeForYouCarouselState();
}

class _HomeForYouCarouselState extends State<HomeForYouCarousel> {
  final _pages = PageController();
  int _selected = 0, _columns = 1;

  @override
  void didUpdateWidget(covariant HomeForYouCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.movies.take(3).map((m) => m.homeKey).join(',') !=
        widget.movies.take(3).map((m) => m.homeKey).join(',')) {
      _selected = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_pages.hasClients) _pages.jumpToPage(0);
        widget.onPageChanged?.call(0);
      });
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _move(int page) {
    if (!_pages.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context) ||
        (page - _selected).abs() > 1) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(page,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final movies = widget.movies.take(3).toList(growable: false);
    if (movies.isEmpty) {
      if (!widget.loading) return const SizedBox.shrink();
      return widget.onTune != null
          ? const _ShelfSkeleton()
          : const _ForYouSkeleton();
    }
    return LayoutBuilder(builder: (context, box) {
      final shelf = widget.onTune != null;
      final columns = movies.length > 1 &&
              box.maxWidth >= 700 &&
              MediaQuery.textScalerOf(context).scale(14) <= 20
          ? 2
          : 1;
      final pageCount = (movies.length / columns).ceil();
      if (_columns != columns) {
        _columns = columns;
        _selected = 0;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (_pages.hasClients) _pages.jumpToPage(0);
          widget.onPageChanged?.call(0);
        });
      }
      Widget card(int index, bool measurement) {
        final movie = movies[index];
        final visible = !measurement && index ~/ columns == _selected;
        return HomeForYouCard(
            gallery: shelf
                ? _Gallery(
                    movies: columns == 1 ? movies : [movie],
                    selected: columns == 1 ? index : 0,
                    onSelect: _move,
                    posterImage: widget.posterImage,
                    measuring: measurement,
                    onOpen: () => widget.onOpen(movie, index),
                    onMore: widget.onMore == null
                        ? null
                        : () => widget.onMore!(movie, index))
                : null,
            key: visible && index < widget.cardKeys.length
                ? widget.cardKeys[index]
                : null,
            movie: movie,
            saved: widget.savedIds.contains(movie.homeKey),
            pending: widget.pendingIds.contains(movie.homeKey),
            watched: movie.previouslyWatched ||
                widget.watchedIds.contains(movie.homeKey),
            posterImage: shelf ? null : widget.posterImage?.call(movie),
            onOpen: measurement ? null : () => widget.onOpen(movie, index),
            onSave: measurement ? null : () => widget.onSave(movie),
            onSeen: measurement ? null : () => widget.onSeen(movie, index),
            onNotInterested:
                measurement ? null : () => widget.onNotInterested(movie),
            onMore: measurement || widget.onMore == null
                ? null
                : () => widget.onMore!(movie, index));
      }

      Widget page(int index, {bool measurement = false}) => shelf &&
              columns == 1
          ? card(index, measurement)
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Align(
                  alignment: Alignment.topCenter,
                  child: columns == 1
                      ? card(index, measurement)
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                              SizedBox(
                                  width: (box.maxWidth - 24) / 2,
                                  child: card(index * columns, measurement)),
                              if (index * columns + 1 < movies.length) ...[
                                const SizedBox(width: 12),
                                SizedBox(
                                    width: (box.maxWidth - 24) / 2,
                                    child:
                                        card(index * columns + 1, measurement))
                              ],
                            ])));
      return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ContentSizedCarousel(
                viewportFraction: 1,
                measurements: shelf
                    ? [
                        for (var i = 0; i < pageCount; i++)
                          page(i, measurement: true)
                      ]
                    : [page(_selected, measurement: true)],
                child: PageView.builder(
                    key: const ValueKey('home-for-you-pages'),
                    controller: _pages,
                    itemCount: pageCount,
                    onPageChanged: (index) {
                      setState(() => _selected = index);
                      widget.onPageChanged?.call(index * columns);
                    },
                    // Neighbouring cards keep natural height while the viewport
                    // follows the selected page during a swipe.
                    itemBuilder: (_, index) => shelf
                        ? page(index)
                        : OverflowBox(
                            alignment: Alignment.topCenter,
                            minHeight: 0,
                            maxHeight: double.infinity,
                            child: page(index)))),
            if (shelf)
              _ShelfFooter(
                  onTune: widget.onTune!,
                  selected: _selected,
                  count: pageCount,
                  onSelect: _move)
            else if (pageCount > 1)
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                IconButton(
                    tooltip: 'Previous recommendation',
                    style:
                        IconButton.styleFrom(minimumSize: const Size(44, 44)),
                    onPressed:
                        _selected > 0 ? () => _move(_selected - 1) : null,
                    icon: const Icon(Icons.chevron_left)),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var i = 0; i < pageCount; i++)
                    Semantics(
                        label: 'For you page ${i + 1} of $pageCount',
                        selected: i == _selected,
                        child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: i == _selected ? 16 : 5,
                            height: 5,
                            decoration: BoxDecoration(
                                color: i == _selected
                                    ? context.colors.primaryTint
                                    : context.colors.tabBarBorder,
                                borderRadius: BorderRadius.circular(3)))),
                ]),
                IconButton(
                    tooltip: 'Next recommendation',
                    style:
                        IconButton.styleFrom(minimumSize: const Size(44, 44)),
                    onPressed: _selected + 1 < pageCount
                        ? () => _move(_selected + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right)),
              ]),
          ]);
    });
  }
}

/// Editorial feature: complete portrait artwork beside natural-height copy.
class HomeForYouCard extends StatelessWidget {
  const HomeForYouCard({
    super.key,
    required this.movie,
    this.saved = false,
    this.pending = false,
    this.watched = false,
    this.posterImage,
    this.onOpen,
    this.onSave,
    this.onSeen,
    this.onNotInterested,
    this.onMore,
    this.gallery,
  });
  final Widget? gallery;
  final MovieShort movie;
  final bool saved, pending, watched;
  final ImageProvider<Object>? posterImage;
  final VoidCallback? onOpen, onSave, onSeen, onNotInterested, onMore;

  @override
  Widget build(BuildContext context) {
    final reasons = movie.recommendationReasons
        .map((r) => r.trim())
        .where((r) => r.isNotEmpty)
        .toSet()
        .toList(growable: false);
    final primary = watched
        ? 'One you might enjoy watching again'
        : reasons.isEmpty
            ? 'Picked from your film taste'
            : reasons.first;
    final explanation = <String>{primary, ...reasons}.toList(growable: false);
    if (gallery != null) return _ShelfCard(card: this, reasons: explanation);
    final year = DateTime.tryParse(movie.releaseDate ?? '')?.year;
    final text = Theme.of(context).textTheme;
    final details =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      InkWell(
          onTap: onOpen,
          onLongPress: onMore,
          child: Text(movie.name,
              style: text.titleMedium?.copyWith(
                  fontSize: 20, height: 1.3, fontWeight: FontWeight.w800))),
      const SizedBox(height: 6),
      Text(
          [if (year != null) '$year', movie.isShow ? 'TV' : 'Film'].join(' · '),
          style: text.bodySmall?.copyWith(color: context.colors.light)),
      const SizedBox(height: 12),
      Text(primary,
          style: text.bodyMedium?.copyWith(color: context.colors.light)),
      const SizedBox(height: 12),
      Semantics(
          selected: saved,
          child: FilledButton.icon(
              key: ValueKey('home-pick-save-${movie.homeKey}'),
              onPressed: pending ? null : onSave,
              style: FilledButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
              icon: Icon(
                  saved
                      ? Icons.bookmark_added_outlined
                      : Icons.bookmark_add_outlined,
                  size: 18),
              label: Text(pending
                  ? 'Saving…'
                  : saved
                      ? 'Saved'
                      : 'Save'))),
      if (saved) ...[
        const SizedBox(height: 4),
        Text('In your watchlist',
            style: text.bodySmall?.copyWith(color: context.colors.primaryText)),
      ],
      if (explanation.length > 1)
        TextButton(
            key: ValueKey('home-pick-why-${movie.homeKey}'),
            style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft),
            onPressed: () => showHomeRecommendationContext(context,
                movie: movie, reasons: explanation),
            child: const Text('Why this pick')),
      HomeRecommendationFriends(movie: movie, reasons: explanation),
    ]);
    return Material(
        color: Colors.transparent,
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(builder: (context, box) {
                final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                // Keep a readable text column on a Pro-sized screen. Larger
                // type reflows below the art; no fixed card height is imposed.
                final stack = box.maxWidth / scale < 300;
                final width = stack
                    ? math.min(144.0, box.maxWidth)
                    : math.min(156.0, box.maxWidth * .42);
                final artwork = InkWell(
                    onTap: onOpen,
                    onLongPress: onMore,
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                        width: width,
                        child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: AspectRatio(
                                aspectRatio: 2 / 3,
                                child: _Poster(
                                    movie: movie, image: posterImage)))));
                return stack
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                            Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: artwork),
                            const SizedBox(height: 16),
                            details,
                          ])
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            artwork,
                            const SizedBox(width: 16),
                            Expanded(child: details)
                          ]);
              }),
              const SizedBox(height: 8),
              Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    TextButton.icon(
                        key: ValueKey('home-pick-seen-${movie.homeKey}'),
                        onPressed: onSeen,
                        style: TextButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            padding: EdgeInsets.zero,
                            foregroundColor: context.colors.textPrimary),
                        icon: Icon(
                            watched ? Icons.replay : Icons.check_circle_outline,
                            size: 18),
                        label: Text(movie.isShow
                            ? 'View show'
                            : watched
                                ? 'Log again'
                                : 'Already seen')),
                    TextButton.icon(
                        key: ValueKey('home-pick-hide-${movie.homeKey}'),
                        onPressed: onNotInterested,
                        style: TextButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            padding: EdgeInsets.zero,
                            foregroundColor: context.colors.light),
                        icon:
                            const Icon(Icons.visibility_off_outlined, size: 18),
                        label: const Text('Not interested')),
                    TextButton.icon(
                        key: ValueKey('home-pick-details-${movie.homeKey}'),
                        onPressed: onOpen,
                        style: TextButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            padding: EdgeInsets.zero),
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.arrow_forward, size: 16),
                        label: const Text('Details')),
                  ]),
            ]));
  }
}

class _Poster extends StatelessWidget {
  const _Poster({required this.movie, this.image});
  final MovieShort movie;
  final ImageProvider<Object>? image;
  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
        color: context.colors.surfaceElevated,
        child: Icon(Icons.local_movies_outlined, color: context.colors.medium));
    if (image != null) return Image(image: image!, fit: BoxFit.contain);
    final url = homeRecommendationImageUrl(movie.poster);
    if (url == null) return fallback;
    return CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.contain,
        placeholder: (_, __) => fallback,
        errorWidget: (_, __, ___) => fallback);
  }
}

class _ForYouSkeleton extends StatelessWidget {
  const _ForYouSkeleton();
  @override
  Widget build(BuildContext context) => const Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 110, height: 165, child: SkeletonBox()),
          SizedBox(width: 12),
          Expanded(
              child: Column(children: [
            SkeletonBox(height: 22),
            SizedBox(height: 12),
            SkeletonBox(height: 54)
          ])),
        ]),
        SizedBox(height: 12),
        SkeletonBox(height: 44),
      ]);
}
