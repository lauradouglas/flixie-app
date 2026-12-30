import 'dart:async';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/models/friend_media_interaction.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/models/movie_short.dart';
import '../home_release_date.dart';
import '../models/home_image_urls.dart';
import '../models/home_section.dart';
import 'compact_trending_friends.dart';
import 'content_sized_carousel.dart';
import 'inspiration_controls.dart';
import 'home_title.dart';
import 'home_carousel_dots.dart';

part 'trending_spotlight.dart';

/// Bounded daily chart with a cinematic Home view and compact split previews.
class CompactTrendingCarousel extends StatefulWidget {
  const CompactTrendingCarousel({
    super.key,
    required this.movies,
    required this.onDetails,
    required this.onSave,
    required this.onTrailer,
    this.onWatch,
    this.onMore,
    this.loading = false,
    this.savedIds = const {},
    this.pendingIds = const {},
    this.friendActivity,
    this.onFriendsRetry,
    this.onPageChanged,
    this.isCurrent,
    this.posterImage,
    this.cinematic = false,
    this.loadDetails,
    this.cachedDetails,
    this.backdropImage,
  });
  final bool cinematic;
  final Future<Movie> Function(int)? loadDetails;
  final Movie? Function(int)? cachedDetails;
  final ImageProvider<Object>? Function(MovieShort)? backdropImage;
  final List<MovieShort> movies;
  final bool loading;
  final Set<int> savedIds, pendingIds;
  final ValueChanged<MovieShort> onDetails, onSave, onTrailer;
  final ValueChanged<MovieShort>? onWatch, onMore;
  final HomeSection<List<FriendMediaInteraction>> Function(int)? friendActivity;
  final ValueChanged<MovieShort>? onFriendsRetry;
  final ValueChanged<int>? onPageChanged;
  final bool Function()? isCurrent;

  /// Bundled artwork for offline previews; production uses Home's image cache.
  final ImageProvider<Object>? Function(MovieShort)? posterImage;

  @override
  State<CompactTrendingCarousel> createState() =>
      _CompactTrendingCarouselState();
}

class _CompactTrendingCarouselState extends State<CompactTrendingCarousel> {
  final _pages = PageController(keepPage: false);
  int _selected = 0;
  int _columns = 1;

  // Older chart responses need a movie lookup. Keep the result by movie ID,
  // including in-flight lookups shared between the neighbour and active page.
  final _details = <int, Movie?>{};
  bool _artworkScheduled = false;
  int _direction = 1;
  String? _lastWarmUrl;
  Timer? _lookAhead;
  ScrollPosition? _vertical;
  bool _active = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _active = TickerMode.valuesOf(context).enabled;
    final position = Scrollable.maybeOf(context, axis: Axis.vertical)?.position;
    if (_vertical != position) {
      _vertical?.removeListener(_scheduleArtwork);
      _vertical = position;
      _vertical?.addListener(_scheduleArtwork);
    }
    _scheduleArtwork();
  }

  bool get _visible {
    if (!mounted ||
        !_active ||
        !widget.cinematic ||
        widget.isCurrent?.call() == false ||
        _selected >= widget.movies.length) {
      return false;
    }
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return false;
    final top = box.localToGlobal(Offset.zero).dy;
    return top < MediaQuery.sizeOf(context).height && top + box.size.height > 0;
  }

  int get _neighbour => _selected + _direction;

  void _scheduleArtwork() {
    _lookAhead?.cancel();
    if (_artworkScheduled || !_active || !widget.cinematic) return;
    _artworkScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _artworkScheduled = false;
      if (!_visible) return;
      // The selected card can display the chart image in its first frame.
      // Only fall back to the detail endpoint for missing artwork.
      unawaited(_prepareArtwork(_selected));
      if (_neighbour < 0 || _neighbour >= math.min(12, widget.movies.length)) {
        return;
      }
      final next = widget.movies[_neighbour];
      if (homeBackdropImageUrl(next) != null ||
          _details.containsKey(next.homeKey)) {
        _warmNeighbour(next);
        return;
      }
      if (widget.loadDetails == null && widget.cachedDetails == null) return;
      // Only speculate on an older API after the visible film has priority.
      // A slow response schedules a fresh opportunity when it completes.
      _lookAhead = Timer(const Duration(milliseconds: 350), () {
        if (!_visible) return;
        final current = widget.movies[_selected];
        if (homeBackdropImageUrl(current) != null ||
            _details[current.homeKey] != null) {
          unawaited(_prepareArtwork(_neighbour));
        }
      });
    });
  }

  Future<void> _prepareArtwork(int index) async {
    final movie = widget.movies[index];
    if (!movie.isShow &&
        homeBackdropImageUrl(movie) == null &&
        !_details.containsKey(movie.id)) {
      final cached = widget.cachedDetails?.call(movie.id);
      final load = widget.loadDetails;
      _details[movie.id] = null;
      try {
        final details = cached?.id == movie.id &&
                homeBackdropImageUrl(movie, fallback: cached?.backdropPath) !=
                    null
            ? cached
            : await load?.call(movie.id);
        if (!mounted ||
            details == null ||
            details.id != movie.id ||
            widget.isCurrent?.call() == false ||
            !_details.containsKey(movie.id)) {
          return;
        }
        _details[movie.id] = details;
        if (_selected < widget.movies.length &&
            widget.movies[_selected].homeKey == movie.homeKey) {
          setState(() {});
          if (_lookAhead?.isActive != true) _scheduleArtwork();
        }
      } catch (error) {
        // A failed speculative read must not prevent a retry on selection.
        if (index != _selected) _details.remove(movie.id);
        debugPrint('Trending artwork unavailable (${error.runtimeType})');
        return;
      }
    }
    if (index == _neighbour &&
        _visible &&
        index < widget.movies.length &&
        widget.movies[index].homeKey == movie.homeKey) {
      _warmNeighbour(widget.movies[index]);
    }
  }

  void _warmNeighbour(MovieShort movie) {
    final url = homeBackdropImageUrl(movie,
        fallback: _details[movie.homeKey]?.backdropPath);
    if (url == null || _lastWarmUrl == url) return;
    _lastWarmUrl = url;
    final image =
        widget.backdropImage?.call(movie) ?? CachedNetworkImageProvider(url);
    unawaited(precacheImage(image, context, onError: (error, stack) {
      if (_lastWarmUrl == url) _lastWarmUrl = null;
    }));
  }

  @override
  void initState() {
    super.initState();
    _notifyVisible();
  }

  void _notifyVisible() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.movies.isNotEmpty) {
          widget.onPageChanged?.call(_selected * _columns);
        }
      });

  @override
  void didUpdateWidget(covariant CompactTrendingCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.movies.map((m) => m.homeKey).join(',') !=
        widget.movies.map((m) => m.homeKey).join(',')) {
      _selected = 0;
      _direction = 1;
      _lastWarmUrl = null;
      final ids = widget.movies.take(12).map((movie) => movie.homeKey).toSet();
      _details.removeWhere((id, _) => !ids.contains(id));
      _scheduleArtwork();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_pages.hasClients) _pages.jumpToPage(0);
        widget.onPageChanged?.call(0);
      });
    } else if (oldWidget.movies != widget.movies) {
      // Optional metadata can arrive without changing the ranking.
      _scheduleArtwork();
    }
  }

  @override
  void dispose() {
    _vertical?.removeListener(_scheduleArtwork);
    _lookAhead?.cancel();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final movies = widget.movies.take(12).toList(growable: false);
    if (movies.isEmpty) {
      return widget.loading
          ? CompactTrendingSkeleton(cinematic: widget.cinematic)
          : const Text('No trending titles are available right now.');
    }
    if (widget.cinematic) {
      final movie = movies[_selected];
      final activity = widget.friendActivity?.call(movie.homeKey);
      Widget slide(int index, {bool measuring = false}) => _Spotlight(
          movie: movies[index],
          rank: index + 1,
          details: _details[movies[index].homeKey],
          carousel: widget,
          measuring: measuring);
      return Column(children: [
        Material(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: Column(children: [
              ContentSizedCarousel(
                  viewportFraction: 1,
                  measurements: [
                    for (var i = 0; i < movies.length; i++)
                      slide(i, measuring: true)
                  ],
                  child: PageView.builder(
                      controller: _pages,
                      itemCount: movies.length,
                      onPageChanged: (index) {
                        _direction = index > _selected ? 1 : -1;
                        setState(() => _selected = index);
                        _scheduleArtwork();
                        widget.onPageChanged?.call(index);
                      },
                      itemBuilder: (_, index) => slide(index))),
              _SpotlightActions(movie: movie, carousel: widget),
              if (activity != null) ...[
                Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: context.colors.tabBarBorder),
                LayoutBuilder(builder: (context, box) {
                  final font = MediaQuery.textScalerOf(context).scale(12);
                  final narrow = box.maxWidth < font * 29;
                  return ConstrainedBox(
                      constraints: BoxConstraints(
                          minHeight: narrow ? font * 3 + 22 : 48),
                      child: CompactTrendingFriends(
                          title: movie.name,
                          activity: activity,
                          onRetry: () => widget.onFriendsRetry?.call(movie),
                          isCurrent: widget.isCurrent));
                })
              ]
            ])),
        if (movies.length > 1)
          if (widget.onWatch != null)
            HomeCarouselDots(
                movies: movies, selected: _selected, controller: _pages)
          else
            _PageDots(count: movies.length, selected: _selected)
      ]);
    }
    Widget card(int index) {
      final movie = movies[index],
          activity = widget.friendActivity?.call(movies[index].homeKey);
      return Align(
          alignment: AlignmentDirectional.topStart,
          child: _CompactCard(
              movie: movie,
              saved: widget.savedIds.contains(movie.homeKey),
              pending: widget.pendingIds.contains(movie.homeKey),
              activity: activity,
              posterImage: widget.posterImage?.call(movie),
              onDetails: () => widget.onDetails(movie),
              onSave: () => widget.onSave(movie),
              onTrailer: () => widget.onTrailer(movie),
              onFriendsRetry: () => widget.onFriendsRetry?.call(movie),
              isCurrent: widget.isCurrent));
    }

    Widget listeningCard(int index) {
      final activity = widget.friendActivity?.call(movies[index].homeKey);
      return activity == null
          ? card(index)
          : ListenableBuilder(
              listenable: activity, builder: (_, __) => card(index));
    }

    return LayoutBuilder(builder: (context, box) {
      final columns = box.maxWidth >= 700 &&
              MediaQuery.textScalerOf(context).scale(1) <= 1.4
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
      Widget page(int index) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: columns == 1
              ? listeningCard(index)
              : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: listeningCard(index * columns)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: index * columns + 1 < movies.length
                          ? listeningCard(index * columns + 1)
                          : const SizedBox()),
                ]));
      return Column(children: [
        ContentSizedCarousel(
            viewportFraction: 1,
            // Hidden taller picks must not push the page indicators down.
            measurements: [page(_selected)],
            child: PageView.builder(
                controller: _pages,
                itemCount: pageCount,
                onPageChanged: (index) {
                  setState(() => _selected = index);
                  widget.onPageChanged?.call(index * columns);
                },
                // Let neighbours retain their natural layout during a swipe.
                itemBuilder: (_, index) => OverflowBox(
                    alignment: Alignment.topCenter,
                    minHeight: 0,
                    maxHeight: double.infinity,
                    child: page(index)))),
        if (pageCount > 1)
          Padding(
              padding: const EdgeInsets.only(top: 12),
              child:
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 0; i < pageCount; i++)
                  Semantics(
                      label: 'Trending page ${i + 1} of $pageCount',
                      selected: i == _selected,
                      child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i == _selected ? 18 : 5,
                          height: 5,
                          decoration: BoxDecoration(
                              color: i == _selected
                                  ? context.colors.primary
                                  : context.colors.tabBarBorder,
                              borderRadius: BorderRadius.circular(3)))),
              ])),
      ]);
    });
  }
}

class _CompactCard extends StatelessWidget {
  const _CompactCard(
      {required this.movie,
      required this.saved,
      required this.pending,
      required this.onDetails,
      required this.onSave,
      required this.onTrailer,
      required this.onFriendsRetry,
      this.activity,
      this.posterImage,
      this.isCurrent});
  final MovieShort movie;
  final bool saved, pending;
  final VoidCallback onDetails, onSave, onTrailer, onFriendsRetry;
  final HomeSection<List<FriendMediaInteraction>>? activity;
  final bool Function()? isCurrent;
  final ImageProvider<Object>? posterImage;

  @override
  Widget build(BuildContext context) {
    final url = homeHeroImageUrl(movie.poster);
    final hidden = hideMovieRatings(context, movie.id, isShow: movie.isShow);
    return Material(
        key: ValueKey('compact-trending-card-${movie.homeKey}'),
        color: Colors.transparent,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: LayoutBuilder(builder: (context, box) {
                final posterWidth = box.maxWidth < 290 ? 88.0 : 100.0;
                return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                          onTap: onDetails,
                          child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: SizedBox(
                                  width: posterWidth,
                                  height: posterWidth * 1.5,
                                  child: posterImage != null
                                      ? Image(
                                          image: posterImage!,
                                          fit: BoxFit.contain)
                                      : url == null
                                          ? const _PosterFallback()
                                          : CachedNetworkImage(
                                              imageUrl: url,
                                              fit: BoxFit.contain,
                                              fadeInDuration: const Duration(
                                                  milliseconds: 180),
                                              placeholder: (_, __) =>
                                                  const SkeletonBox(
                                                      borderRadius: 0),
                                              errorWidget: (_, __, ___) =>
                                                  const _PosterFallback())))),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            InkWell(
                                onTap: onDetails,
                                child: Text(movie.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800))),
                            if (movie.releaseDate?.trim().isNotEmpty ==
                                true) ...[
                              const SizedBox(height: 4),
                              Text(formatHomeReleaseDate(movie.releaseDate!),
                                  style: TextStyle(
                                      color: context.colors.light,
                                      fontSize: 12)),
                            ],
                            if (movie.isShow) ...[
                              const SizedBox(height: 4),
                              Text('TV show',
                                  style: TextStyle(
                                      color: context.colors.light,
                                      fontSize: 12)),
                            ],
                            const SizedBox(height: 9),
                            if (hidden)
                              Text('Rate to see score',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: context.colors.light))
                            else if ((movie.voteAverage ?? 0) > 0)
                              Row(mainAxisSize: MainAxisSize.min, children: [
                                Icon(Icons.star_rounded,
                                    size: 18, color: context.colors.warning),
                                const SizedBox(width: 4),
                                Text(movie.voteAverage!.toStringAsFixed(1),
                                    style: TextStyle(
                                        color: context.colors.warning,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800)),
                              ]),
                            const SizedBox(height: 9),
                            Wrap(spacing: 4, runSpacing: 4, children: [
                              if (movie.trailer?.key?.trim().isNotEmpty == true)
                                IconButton(
                                    tooltip: 'Trailer for ${movie.name}',
                                    onPressed: onTrailer,
                                    style: IconButton.styleFrom(
                                        minimumSize: const Size(44, 44),
                                        backgroundColor:
                                            context.colors.surfaceElevated,
                                        foregroundColor: context.colors.danger),
                                    icon: const Icon(Icons.play_arrow_rounded,
                                        size: 21)),
                              IconButton(
                                  tooltip: saved
                                      ? 'Remove ${movie.name} from watchlist'
                                      : 'Save ${movie.name}',
                                  onPressed: pending ? null : onSave,
                                  style: IconButton.styleFrom(
                                      minimumSize: const Size(44, 44),
                                      backgroundColor:
                                          context.colors.surfaceElevated,
                                      foregroundColor: saved
                                          ? context.colors.primary
                                          : context.colors.primaryText),
                                  icon: pending
                                      ? const SizedBox.square(
                                          dimension: 17,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2))
                                      : Icon(
                                          saved
                                              ? Icons.bookmark_rounded
                                              : Icons.bookmark_outline_rounded,
                                          size: 21)),
                              IconButton(
                                  tooltip: 'Details for ${movie.name}',
                                  onPressed: onDetails,
                                  style: IconButton.styleFrom(
                                      minimumSize: const Size(44, 44),
                                      backgroundColor:
                                          context.colors.surfaceElevated),
                                  icon: const Icon(Icons.info_outline_rounded,
                                      size: 21)),
                            ]),
                          ])),
                    ]);
              })),
          if (activity != null) ...[
            Divider(height: 1, color: context.colors.tabBarBorder),
            CompactTrendingFriends(
                title: movie.name,
                activity: activity!,
                onRetry: onFriendsRetry,
                isCurrent: isCurrent),
          ],
        ]));
  }
}

class _PosterFallback extends StatelessWidget {
  const _PosterFallback();
  @override
  Widget build(BuildContext context) => ColoredBox(
      color: context.colors.surfaceElevated,
      child: Icon(Icons.local_movies_outlined, color: context.colors.medium));
}

class CompactTrendingSkeleton extends StatelessWidget {
  const CompactTrendingSkeleton({super.key, this.cinematic = false});
  final bool cinematic;
  @override
  Widget build(BuildContext context) => cinematic
      ? const _SpotlightSkeleton()
      : Semantics(
          label: 'Loading trending titles',
          child: ExcludeSemantics(
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      color: context.colors.surface,
                      borderRadius: BorderRadius.circular(14)),
                  child:
                      const Column(mainAxisSize: MainAxisSize.min, children: [
                    Padding(
                        padding: EdgeInsets.all(12),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonBox(
                                  width: 100, height: 150, borderRadius: 8),
                              SizedBox(width: 12),
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    SkeletonBox(height: 22),
                                    SizedBox(height: 9),
                                    SkeletonBox(width: 88, height: 12),
                                    SizedBox(height: 16),
                                    SkeletonBox(width: 44, height: 16),
                                    SizedBox(height: 12),
                                    SkeletonBox(
                                        width: 96, height: 44, borderRadius: 9),
                                  ])),
                            ])),
                    Padding(
                        padding: EdgeInsets.all(12),
                        child: SkeletonBox(height: 24)),
                  ]))));
}
