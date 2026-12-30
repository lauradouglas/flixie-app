import 'home_carousel_dots.dart';
import 'home_recommendation_context.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/widgets/content_sized_carousel.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_title.dart';

class HomeSpotlightCarousel extends StatefulWidget {
  const HomeSpotlightCarousel({
    super.key,
    required this.movies,
    required this.onDetails,
    required this.onSave,
    required this.onWatch,
    this.savedIds = const {},
    this.pendingIds = const {},
    this.cardKeys = const [],
    this.onMore,
    this.onPageChanged,
    this.isRewatch,
  });

  final List<MovieShort> movies;
  final Set<int> savedIds, pendingIds;
  final List<GlobalKey> cardKeys;
  final ValueChanged<MovieShort>? onMore;
  final ValueChanged<int>? onPageChanged;
  final bool Function(MovieShort)? isRewatch;
  final ValueChanged<MovieShort> onDetails, onSave, onWatch;

  @override
  State<HomeSpotlightCarousel> createState() => _HomeSpotlightCarouselState();
}

class _HomeSpotlightCarouselState extends State<HomeSpotlightCarousel> {
  final _pages = PageController(keepPage: false);
  int _page = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.movies.isNotEmpty) {
        widget.onPageChanged?.call(_page);
      }
    });
  }

  @override
  void didUpdateWidget(HomeSpotlightCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.movies.firstOrNull?.homeKey !=
            widget.movies.firstOrNull?.homeKey ||
        _page >= widget.movies.length) {
      _page = 0;
      if (_pages.hasClients) _pages.jumpToPage(0);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final movies = widget.movies.take(4).toList();
    if (movies.isEmpty) return const SizedBox.shrink();
    Widget card(int index, {bool measuring = false}) {
      final movie = movies[index];
      return _FeaturedFilm(
          key: !measuring && index == _page && index < widget.cardKeys.length
              ? widget.cardKeys[index]
              : null,
          movie: movie,
          saved: widget.savedIds.contains(movie.homeKey),
          measuring: measuring,
          onDetails: () => widget.onDetails(movie),
          onSave: widget.pendingIds.contains(movie.homeKey)
              ? null
              : () => widget.onSave(movie),
          onWatch: () => widget.onWatch(movie),
          onMore: widget.onMore == null ? null : () => widget.onMore!(movie),
          rewatch: widget.isRewatch?.call(movie));
    }

    if (movies.length == 1) return card(0);
    return Column(children: [
      ContentSizedCarousel(
          viewportFraction: 1,
          measurements: [
            for (var i = 0; i < movies.length; i++) card(i, measuring: true)
          ],
          child: PageView.builder(
            controller: _pages,
            itemCount: movies.length,
            onPageChanged: (i) {
              setState(() => _page = i);
              widget.onPageChanged?.call(i);
            },
            itemBuilder: (_, i) => Center(child: card(i)),
          )),
      HomeCarouselDots(movies: movies, selected: _page, controller: _pages),
    ]);
  }
}

class _FeaturedFilm extends StatelessWidget {
  const _FeaturedFilm(
      {super.key,
      required this.movie,
      required this.rewatch,
      required this.onMore,
      required this.saved,
      required this.measuring,
      required this.onDetails,
      required this.onSave,
      required this.onWatch});
  final MovieShort movie;
  final bool saved, measuring;
  final VoidCallback onDetails, onWatch;
  final VoidCallback? onSave, onMore;
  final bool? rewatch;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 510;
        final compact = MediaQuery.sizeOf(context).height <= 480 && !wide;
        final narrow = box.maxWidth < 330;
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final stack = box.maxWidth < 270 * scale;
        final posterWidth = math.min(
            compact ? 125.0 : 176.0, box.maxWidth * (narrow ? .36 : .42));
        final poster = SizedBox(
            width: posterWidth,
            child: measuring
                ? const AspectRatio(aspectRatio: 2 / 3)
                : Semantics(
                    button: true,
                    label: 'View ${movie.name}',
                    child: InkWell(
                        onTap: onDetails,
                        onLongPress: onMore,
                        child: HomePoster(movie))));
        final summary = movie.overview?.trim() ?? '';
        final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                  button: true,
                  child: InkWell(
                      onTap: onDetails,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(movie.name,
                                style: TextStyle(
                                    fontSize: compact
                                        ? 18
                                        : wide
                                            ? 27
                                            : narrow
                                                ? 19
                                                : 21,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -.5,
                                    height: 1.22)),
                            const SizedBox(height: 5),
                            HomeTitleMetadata(movie),
                            if (rewatch == null && summary.isNotEmpty) ...[
                              SizedBox(
                                  height: compact
                                      ? 4
                                      : narrow
                                          ? 7
                                          : 10),
                              Text(summary,
                                  maxLines: compact
                                      ? 2
                                      : wide
                                          ? 4
                                          : 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      color: context.colors.lightTint,
                                      fontSize: 12,
                                      height: 1.5)),
                            ]
                          ]))),
              if (rewatch != null)
                HomePickReason(
                    movie: movie, measuring: measuring, watched: rewatch!),
              SizedBox(
                  height: compact
                      ? 6
                      : narrow
                          ? 10
                          : 14),
              ConstrainedBox(
                  constraints:
                      BoxConstraints(maxWidth: math.max(224, 174 * scale)),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        HomeSaveButton(
                            key: measuring
                                ? null
                                : ValueKey('home-pick-save-${movie.homeKey}'),
                            saved: saved,
                            onSave: onSave),
                        Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                  child: TextButton.icon(
                                      onPressed: onWatch,
                                      style: TextButton.styleFrom(
                                          textStyle: Theme.of(context)
                                              .textTheme
                                              .labelLarge
                                              ?.copyWith(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w700),
                                          foregroundColor:
                                              context.colors.primaryText,
                                          minimumSize: const Size(0, 44),
                                          padding: EdgeInsets.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap),
                                      label: const Text('Where to watch'),
                                      iconAlignment: IconAlignment.end,
                                      icon: const Icon(Icons.chevron_right,
                                          size: 18))),
                              if (onMore != null)
                                IconButton(
                                    key: measuring
                                        ? null
                                        : ValueKey(
                                            'home-pick-options-${movie.homeKey}'),
                                    tooltip: 'Options for ${movie.name}',
                                    onPressed: onMore,
                                    icon:
                                        const Icon(Icons.more_horiz, size: 20)),
                            ]),
                      ]))
            ]);
        if (stack) {
          return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: poster),
                const SizedBox(height: 12),
                copy
              ]);
        }
        return Row(children: [
          poster,
          SizedBox(
              width: wide
                  ? 24
                  : narrow
                      ? 12
                      : 16),
          Expanded(child: copy)
        ]);
      });
}
