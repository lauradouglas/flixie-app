import 'home_tablet_layout.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/auth/startup_trace.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watch_soon_section.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../data/home_watchlist_data_service.dart';
import '../controllers/home_watchlist_controller.dart';
import '../home_personal_selection.dart';
import 'home_personal_skeleton.dart';
import 'home_diary_card.dart';
import 'home_watchlist_film_card.dart';
import '../home_cinema_showtimes.dart';
import 'continue_watching_carousel.dart';
import 'package:flixie_app/models/continue_watching_show.dart';

/// Explicit Watch soon, confirmed TV progress, the last diary entry, then a save.
/// All content is supplied for this viewer; an empty account gets no pretend cue.
class HomePersonalSection extends StatefulWidget {
  const HomePersonalSection(
      {super.key,
      required this.latestDiary,
      required this.onLog,
      this.loading = false,
      this.continueWatching = const [],
      this.continueWatchingKey,
      this.onContinue,
      this.onRemoveContinue});
  final List<ContinueWatchingShow> continueWatching;

  /// Shares active episode actions with Home's lower rail when priority changes.
  final Key? continueWatchingKey;
  final ValueChanged<ContinueWatchingShow>? onContinue, onRemoveContinue;
  final bool loading;
  final MovieWatchEntry? latestDiary;
  final ValueChanged<WatchlistMovieDetails> onLog;

  @override
  State<HomePersonalSection> createState() => _HomePersonalSectionState();
}

class _HomePersonalSectionState extends State<HomePersonalSection> {
  WatchSoonController? _controller;
  String? _owner;
  bool _resolved = false;
  int? _shownWatchSoon;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = context.read<WatchSoonController?>();
    if (!identical(controller, _controller)) {
      _controller = controller;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller?.activate();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = _content(context);
    if (MediaQuery.disableAnimationsOf(context)) return content;
    return AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: content);
  }

  Widget _content(BuildContext context) {
    final user = context.watch<AuthProvider>().dbUser;
    if (user == null) return const SizedBox.shrink();
    final soon = context.watch<WatchSoonController?>();
    if (_owner != user.id) {
      _owner = user.id;
      _resolved = false;
      _shownWatchSoon = null;
    }
    // The explicit priority is independent of the slower diary/TV requests.
    if (soon?.items.isNotEmpty == true) {
      final movieId = soon!.items.first.id;
      if (_shownWatchSoon != movieId) {
        _shownWatchSoon = movieId;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted &&
              context.read<AuthProvider>().dbUser?.id == user.id &&
              soon.items.firstOrNull?.id == movieId) {
            StartupTrace.mark('home-watch-soon-rendered');
          }
        });
      }
      _resolved = true;
      return Padding(
          padding: EdgeInsets.symmetric(
              horizontal: HomeTabletLayout.active(context) ? 0 : 20),
          child: WatchSoonSection(home: true, onLog: widget.onLog));
    }
    // Ready TV does not wait for diary or Watch soon. A returned film priority
    // takes the branch above; Home then keeps TV in its lower continuation rail.
    final inset = HomeTabletLayout.active(context) ? 0.0 : 20.0;
    if (widget.continueWatching.isNotEmpty && widget.onContinue != null) {
      _resolved = true;
      return Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: ContinueWatchingCarousel(
              key: widget.continueWatchingKey,
              heading: 'Continue watching',
              shows: widget.continueWatching,
              previewLimit: 1,
              contentPadding: EdgeInsets.zero,
              onTap: widget.onContinue!,
              onRemove: widget.onRemoveContinue));
    }
    // A ready diary can occupy the same slot until a higher priority arrives.
    final diary = widget.latestDiary;
    if (diary != null && diary.userId == user.id && !diary.removed) {
      _resolved = true;
      return Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: HomeDiaryCard(
              entry: diary, onOpen: () => context.push('/profile/diary')));
    }
    final pending =
        widget.loading || (soon != null && !soon.loaded && soon.error == null);
    if (!_resolved && pending) return const HomePersonalSkeleton();
    _resolved = true;
    final films = homeSavedFilms(user);
    if (films.isEmpty) {
      return Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: context.colors.surfaceElevated,
                  foregroundColor: context.colors.textPrimary,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11))),
              onPressed: () => context.go('/search?focus=1'),
              icon: Icon(Icons.search, color: context.colors.primaryText),
              label: const Text('Search films and shows')));
    }
    final movie = films.first;
    return Padding(
        padding: EdgeInsets.symmetric(horizontal: inset),
        child: Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
                color: context.colors.surfaceElevated,
                borderRadius: BorderRadius.circular(16)),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(
                        child: Text('One you saved',
                            style: Theme.of(context).textTheme.titleLarge)),
                    IconButton(
                        onPressed: () => context.go('/watchlist'),
                        tooltip: 'See all saved films',
                        icon: const Icon(Icons.arrow_forward))
                  ]),
                  const SizedBox(height: 10),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _Poster(movie: movie, width: 76),
                    const SizedBox(width: 14),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(movie.title,
                              style: Theme.of(context).textTheme.headlineSmall),
                          const SizedBox(height: 6),
                          Text('In your watchlist',
                              style: Theme.of(context).textTheme.bodySmall),
                        ])),
                  ]),
                  const SizedBox(height: 14),
                  Text('Ready when you’re choosing your next film.',
                      style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 14),
                  Wrap(spacing: 10, runSpacing: 8, children: [
                    FilledButton.icon(
                        onPressed: () => context.push(movieDetailPath(movie.id,
                            source: DetailSource.watchlist)),
                        icon: const Icon(Icons.tv_outlined),
                        label: const Text('Watch options')),
                    TextButton.icon(
                        onPressed: () => widget.onLog(movie),
                        icon: const Icon(Icons.check),
                        label: const Text('Log watch')),
                  ]),
                ])));
  }
}

class HomeSavedFilmRail extends StatefulWidget {
  const HomeSavedFilmRail(
      {super.key,
      this.loading = false,
      this.service,
      this.embedded = false,
      this.active});
  final bool embedded;
  final bool? active;
  final bool loading;
  final HomeWatchlistDataService? service;

  @override
  State<HomeSavedFilmRail> createState() => HomeSavedFilmRailState();
}

class HomeSavedFilmRailState extends State<HomeSavedFilmRail> {
  HomeWatchlistController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??= HomeWatchlistController(
        service: widget.service ??
            context.read<HomeWatchlistDataService?>() ??
            const HomeWatchlistDataService());
    final auth = context.watch<AuthProvider>();
    _controller!
      ..setActive(widget.active ?? TickerMode.valuesOf(context).enabled)
      ..sync(auth.dbUser, auth.cachedUserWatchProviderIds);
  }

  @override
  void didUpdateWidget(covariant HomeSavedFilmRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active != oldWidget.active) {
      _controller!
          .setActive(widget.active ?? TickerMode.valuesOf(context).enabled);
    }
  }

  Future<void> refresh() async => _controller?.refresh();

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;
    return ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final content = _content(context);
          if (MediaQuery.disableAnimationsOf(context)) return content;
          return AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: content);
        });
  }

  Widget _content(BuildContext context) {
    final user = context.read<AuthProvider>().dbUser;
    if (user == null) return const SizedBox.shrink();
    final controller = _controller!;
    final pending = (widget.loading && !user.hasLibrarySnapshot) ||
        (controller.loading && controller.picks.isEmpty);
    if (!pending && !controller.hasSavedFilms) {
      return widget.embedded
          ? const Text(
              'Save films to your watchlist to see where to watch them here.')
          : const SizedBox.shrink();
    }
    final picks = controller.picks;
    return Padding(
        padding: widget.embedded
            ? EdgeInsets.zero
            : const EdgeInsets.fromLTRB(16, 4, 16, 22),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (!widget.embedded)
            Row(children: [
              Expanded(
                  child: Text('Your watchlist',
                      style: Theme.of(context).textTheme.titleLarge)),
              TextButton(
                  onPressed: () => context.go('/watchlist'),
                  child: const Text('See all'))
            ]),
          if (!widget.embedded) ...[
            Text(
                'Find something to watch on your services or at the cinema, with new releases first.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: context.colors.light)),
            const SizedBox(height: 16)
          ],
          if (!pending && picks.isEmpty)
            Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                    color: context.colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(14)),
                child: Text(
                    'We couldn’t confirm any picks on your services or at the cinema just now. See all to browse your full watchlist.',
                    style: Theme.of(context).textTheme.bodyMedium))
          else
            HomeWatchlistFilmRail(
                highlights: widget.embedded,
                picks: picks,
                loading: pending,
                onOpen: (pick) => context.push(movieDetailPath(pick.movie.id,
                    source: DetailSource.watchlist)),
                onShowtimes: (pick) =>
                    openHomeShowtimes(context, pick.movie.title)),
        ]));
  }
}

class _Poster extends StatelessWidget {
  const _Poster({required this.movie, required this.width});
  final WatchlistMovieDetails movie;
  final double width;
  @override
  Widget build(BuildContext context) {
    final path = movie.posterPath;
    return SizedBox(
        width: width,
        height: width * 1.5,
        child: path?.isNotEmpty == true
            ? CachedNetworkImage(
                imageUrl: path!.startsWith('http')
                    ? path
                    : 'https://image.tmdb.org/t/p/w185$path',
                fit: BoxFit.contain,
                errorWidget: (_, __, ___) =>
                    const Icon(Icons.local_movies_outlined))
            : const Icon(Icons.local_movies_outlined));
  }
}
