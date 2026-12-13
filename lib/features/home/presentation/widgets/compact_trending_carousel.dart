import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/models/friend_media_interaction.dart';
import 'package:flixie_app/models/movie_short.dart';
import '../home_release_date.dart';
import '../models/home_image_urls.dart';
import '../models/home_section.dart';
import 'compact_trending_friends.dart';
import 'content_sized_carousel.dart';

/// The Trending tab's compact split cards. Cinema/full browsing keeps its renderer.
class CompactTrendingCarousel extends StatefulWidget {
  const CompactTrendingCarousel({
    super.key,
    required this.movies,
    required this.onDetails,
    required this.onSave,
    required this.onTrailer,
    this.loading = false,
    this.savedIds = const {},
    this.pendingIds = const {},
    this.friendActivity,
    this.onFriendsRetry,
    this.onPageChanged,
    this.isCurrent,
    this.posterImage,
  });
  final List<MovieShort> movies;
  final bool loading;
  final Set<int> savedIds, pendingIds;
  final ValueChanged<MovieShort> onDetails, onSave, onTrailer;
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
  final _pages = PageController();
  int _selected = 0;
  int _columns = 1;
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

  @override
  Widget build(BuildContext context) {
    final movies = widget.movies.take(12).toList(growable: false);
    if (movies.isEmpty) {
      return widget.loading
          ? const CompactTrendingSkeleton()
          : const Text('No trending titles are available right now.');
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
  const CompactTrendingSkeleton({super.key});
  @override
  Widget build(BuildContext context) => Semantics(
      label: 'Loading trending titles',
      child: ExcludeSemantics(
          child: DecoratedBox(
              decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(14)),
              child: const Column(mainAxisSize: MainAxisSize.min, children: [
                Padding(
                    padding: EdgeInsets.all(12),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBox(width: 100, height: 150, borderRadius: 8),
                          SizedBox(width: 12),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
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
