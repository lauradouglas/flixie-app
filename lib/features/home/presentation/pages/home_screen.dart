import 'package:uuid/uuid.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/home_watch_plans_carousel.dart';
import 'package:flixie_app/features/watchlist/presentation/watchlist_save_feedback.dart';
import 'package:flixie_app/features/movies/presentation/watch_log_feedback.dart';
import '../widgets/home_personal_section.dart';
import '../widgets/home_diary_card.dart';
import '../home_personal_selection.dart';
import '../widgets/home_discovery_section.dart';
import '../widgets/home_for_you_carousel.dart';
import '../widgets/home_friends_section.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/features/curated_lists/presentation/widgets/curated_lists_home_section.dart';
import 'package:flixie_app/features/flixie_picks/presentation/widgets/flixie_picks_home_section.dart';
import '../widgets/home_cinema_country_action.dart';
import 'package:flixie_app/features/pip/presentation/widgets/pip_companion.dart';
import 'package:flixie_app/core/reviews/app_review_service.dart';
import '../../../taste/presentation/widgets/taste_home_card.dart';
import '../widgets/home_startup_gate.dart';
import '../home_startup_preparation.dart';
import 'package:flixie_app/features/movies/models/watch_log_details.dart';
import '../widgets/cinema_list.dart';
import 'package:flixie_app/features/movies/presentation/trailers/trailer_player_sheet.dart';
import '../widgets/recommendations_loading_card.dart';
import '../models/home_watch_plan_layout.dart';
import '../widgets/home_watch_plan_column.dart';
import '../widgets/home_tablet_layout.dart';
import 'package:flixie_app/features/guest/presentation/guest_home_screen.dart';
import '../widgets/in_cinemas_section.dart';
import '../models/home_image_urls.dart';
import '../widgets/trending_carousel.dart';
import '../widgets/compact_trending_carousel.dart';
import '../../data/continue_watching_store.dart';
import '../controllers/home_controller.dart';
import '../controllers/home_watch_plans_controller.dart';
import '../widgets/home_session_updates.dart';
import 'package:flixie_app/core/widgets/flixie_refresh.dart';
import 'package:flixie_app/core/storage/library_image_warmup.dart';
import 'package:flixie_app/core/widgets/flixie_section_header.dart';
import 'package:flixie_app/features/home/presentation/widgets/find_tonights_film_section.dart';
import 'package:flixie_app/core/auth/startup_trace.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';

import 'dart:async';
import 'package:flixie_app/features/taste/models/taste_interest_changes.dart';
import 'package:flixie_app/features/pip_games/presentation/widgets/pip_games_home_entry.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderOffstage;
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';

import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/review.dart';
import 'package:flixie_app/models/watch_request.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'package:flixie_app/models/user.dart' as models;
import 'package:flixie_app/features/watchlist/presentation/controllers/watchlist_actions_controller.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/data/show_service.dart';
import 'package:flixie_app/features/home/data/recommendation_service.dart';
import 'package:flixie_app/features/social/data/watch_plan_visibility_store.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/core/navigation/tab_refresh_controller.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/core/widgets/flixie_page.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';
import 'package:flixie_app/core/widgets/startup_projection.dart';
import 'package:flixie_app/features/movies/presentation/widgets/home_season_rating_reminder.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:flixie_app/core/analytics/recommendation_attribution.dart';
import 'package:flixie_app/features/home/presentation/widgets/greeting_header.dart';
import 'package:flixie_app/features/home/presentation/widgets/section_header.dart';
import 'package:flixie_app/features/home/presentation/widgets/continue_watching_carousel.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_community_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/personalized_recommendation_card.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_log_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/write_review_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_request_sheet.dart';
import 'package:flixie_app/features/home/presentation/models/home_watch_plan_state.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_watch_plan_card.dart';

class HomeScreen extends StatefulWidget {
  /// Starts an independent screen session in native benchmark fixtures.
  @visibleForTesting
  static void clearSessionSnapshotForTesting() {
    // Test-only bridge preserves the existing native fixture entry point.
    // ignore: invalid_use_of_visible_for_testing_member
    HomeController.clearSessionSnapshotForTesting();
  }

  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  // Keep hero carousel concise so primary CTA and dots remain visible above fold.

  late final HomeController _home;
  bool _didCreateController = false;
  final _curatedListsKey = GlobalKey<CuratedListsHomeSectionState>();
  final _cinemasKey = GlobalKey<InCinemasSectionState>();
  final _communityKey = GlobalKey<HomeCommunitySectionState>();
  final _friendsKey = GlobalKey<HomeFriendsSectionState>();
  final _savedFilmsKey = GlobalKey<HomeSavedFilmRailState>();
  // Reparent the same cards when a late Watch soon priority takes the top slot.
  // Their in-flight saves and catch-up controller must survive that move.
  final _continueWatchingKey = GlobalKey();
  final _seasonRatingReminderKey = GlobalKey();
  List<MovieShort> get _featuredMovies => _home.trending.value.data;
  List<MovieShort> get _forYouMovies => _home.recommendations.value.data;
  List<ContinueWatchingShow> get _continueWatchingShows =>
      _home.continueWatching.value.data;
  Set<int> get _watchlistUpdatesInFlight => _home.watchlist.value.data.pending;
  Set<int> get _watchlistMovieIds => _home.watchlist.value.data.ids;
  List<WatchRequest> get _watchPlansToShow => _home.watchPlans.plans;
  final _startupWordmarkKey = GlobalKey();
  bool _handoffCompleted = false;
  final _initialHomeReveal = Completer<void>();
  final _startupPreparationCancelled = Completer<void>();
  void Function(Future<bool>)? _prepareStartup;
  bool _initialHomeRevealed = false;
  bool get _isLoadingWatchPlans => _home.watchPlans.loading;
  bool get _isLoading => _home.trending.value.loading;
  bool get _isLoadingRecommendations => _home.recommendations.value.loading;
  String? get _error => _home.trending.value.error;
  final WatchlistActionsController _watchlistActions =
      WatchlistActionsController.instance;
  final PageController _forYouPageController = PageController(
    viewportFraction: 0.88,
  );
  final PageController _tabletForYouPageController =
      PageController(viewportFraction: .56);
  final PageController _portraitForYouPageController =
      PageController(viewportFraction: .5);
  final ScrollController _watchPlansScrollController = ScrollController();
  final ScrollController _homeScrollController = ScrollController();
  final _forYouPreviewKeys = List.generate(3, (_) => GlobalKey());
  bool _recommendationVisibilityCheckScheduled = false;
  final ValueNotifier<int> _forYouPage = ValueNotifier(0);
  final ValueNotifier<int> _watchPlansPage = ValueNotifier(0);
  final ValueNotifier<double?> _watchPlansCardHeight = ValueNotifier(null);
  String? _watchPlansHeightSignature;
  bool _tracedPlanFrame = false;

  // Preserve the ranking returned by the trending endpoint. Recommendations
  // load independently and must not reshuffle an already-visible carousel.
  List<MovieShort> get _heroMovies => _featuredMovies;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final startup = StartupProjectionScope.maybeOf(context);
    if (_didCreateController) {
      _scheduleRecommendationVisibilityCheck();
      return;
    }
    _didCreateController = true;
    _prepareStartup =
        startup != null && startup.covering ? startup.onHomePreparation : null;
    StartupTrace.mark('home.mounted');
    _home = HomeController(
      auth: context.read<AuthProvider>(),
      continueStore: context.read<ContinueWatchingStore?>(),
      watchPlans: HomeWatchPlansController(context.read<WatchRequestCache>()),
      firstHomeReveal: _initialHomeReveal.future,
      onTrendingReady: (movies, user) {
        if (!mounted) return;
        unawaited(_precacheInitialHomeImages(movies));
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          StartupTrace.mark('usable-home-frame');
          if (user != null) unawaited(_warmLibraryImages(user));
        });
      },
    );
    if (_home.trending.value.data.isNotEmpty) {
      unawaited(_precacheInitialHomeImages(_home.trending.value.data));
    }
    _home.recommendations.addListener(_scheduleRecommendationVisibilityCheck);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    TabRefreshController.watchPlans.addListener(_refreshWatchPlanReminders);
    // Listen for dbUser becoming available after auth resolves
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      TabRefreshController.home.addListener(_onHomeTabRefresh);
      _homeScrollController.addListener(_scheduleRecommendationVisibilityCheck);
      _home.start();
      _prepareStartup?.call(_prepareInitialHome());
    });
  }

  @override
  void dispose() {
    _startupPreparationCancelled.complete();
    WidgetsBinding.instance.removeObserver(this);
    TabRefreshController.watchPlans.removeListener(_refreshWatchPlanReminders);
    _home.recommendations
        .removeListener(_scheduleRecommendationVisibilityCheck);
    if (!_initialHomeReveal.isCompleted) _initialHomeReveal.complete();
    _home.dispose();
    TabRefreshController.home.removeListener(_onHomeTabRefresh);
    _forYouPageController.dispose();
    _portraitForYouPageController.dispose();
    _tabletForYouPageController.dispose();
    _watchPlansScrollController.dispose();
    _homeScrollController.dispose();
    _forYouPage.dispose();
    _watchPlansPage.dispose();
    _watchPlansCardHeight.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(_home.refreshContinueWatching());
      unawaited(_preloadInitialWatchPlans(context.read<AuthProvider>().dbUser,
          force: false));
    }
  }

  void _refreshWatchPlanReminders() {
    if (mounted) {
      unawaited(_preloadInitialWatchPlans(context.read<AuthProvider>().dbUser));
    }
  }

  void _onHomeTabRefresh() {
    if (!mounted || !_homeScrollController.hasClients) return;
    unawaited(_preloadInitialWatchPlans(context.read<AuthProvider>().dbUser));
    unawaited(
      _homeScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  Future<void> _refreshAll() async {
    final primary = Future.wait([
      _loadAll(refreshRecommendations: true, showFullLoading: false),
      if (context.read<WatchSoonController?>() case final controller?)
        controller.refresh(),
    ]);
    // Give the first card (including the diary preview) the first network
    // requests and a frame to paint before refreshing the lower sections.
    final session = _home.session;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_home.ownsSession(session)) return;
      unawaited(_savedFilmsKey.currentState?.refresh());
      unawaited(_curatedListsKey.currentState?.refresh());
      unawaited(_cinemasKey.currentState?.refresh());
      unawaited(_communityKey.currentState?.refresh());
      unawaited(_friendsKey.currentState?.refresh());
    });
    await primary;
  }

  Future<void> _loadAll({
    bool refreshRecommendations = false,
    bool showFullLoading = true,
    bool refreshProfile = true,
  }) =>
      _home.load(
          refreshRecommendations: refreshRecommendations,
          showFullLoading: showFullLoading,
          refreshProfile: refreshProfile);

  Future<void> _preloadInitialWatchPlans(models.User? user,
          {bool force = true}) =>
      _home.watchPlans.load(user, force: force);

  String? _libraryImagesWarmedFor;
  Future<void> _warmLibraryImages(models.User user) async {
    if (_libraryImagesWarmedFor == user.id) return;
    _libraryImagesWarmedFor = user.id;
    // Sequential, bounded decoding avoids competing with the Home hero.
    for (final url in libraryPosterWarmupUrls(user)) {
      if (!mounted || context.read<AuthProvider>().dbUser?.id != user.id) {
        return;
      }
      await precacheImage(
          libraryPosterWarmupProvider(
              url, MediaQuery.devicePixelRatioOf(context)),
          context,
          onError: (_, __) {});
    }
  }

  Future<void> _precacheInitialHomeImages(
    List<MovieShort> trendingMovies,
  ) async {
    final urls = homeImageWarmupUrls(
      trending: trendingMovies,
      recommendations: _forYouMovies,
      continueWatching: _continueWatchingShows,
    );
    if (urls.isEmpty) return;

    await Future.wait(
      urls.map(
        (url) => precacheImage(
          CachedNetworkImageProvider(url),
          context,
        ).catchError((_) {}),
      ),
    ).timeout(const Duration(seconds: 4), onTimeout: () => []);
  }

  MovieWatchEntry? _recentDiary(String? owner) {
    final entry = _home.latestDiary.value.data;
    if (entry == null ||
        entry.userId != owner ||
        homeRecentDiaryDay(entry) == null) {
      return null;
    }
    return entry;
  }

  Future<bool> _prepareInitialHome() {
    final auth = context.read<AuthProvider>();
    final owner = auth.dbUser?.id;
    if (owner == null) return Future.value(true);
    final soon = context.read<WatchSoonController?>();
    // These sources share one slot. Only wait for all three when none has
    // supplied a card and we still need to determine the empty fallback.
    bool personalReady() =>
        soon?.items.isNotEmpty == true ||
        _continueWatchingShows.isNotEmpty ||
        _recentDiary(owner) != null ||
        (!_home.latestDiary.value.loading &&
            !_home.continueWatching.value.loading &&
            (soon == null || soon.loaded || soon.error != null));

    return prepareHomeStartup(
      signals: [
        _home.trending,
        _home.latestDiary,
        _home.watchlist,
        _home.continueWatching,
        if (soon != null) soon,
      ],
      isCurrent: () =>
          mounted &&
          !_startupPreparationCancelled.isCompleted &&
          auth.dbUser?.id == owner,
      dataReady: () =>
          (!_home.trending.value.loading || _featuredMovies.isNotEmpty) &&
          !_home.watchlist.value.loading &&
          personalReady(),
      cancelled: _startupPreparationCancelled.future,
      warmArtwork: () async {
        final urls = <String>{
          ...homeImageWarmupUrls(
              trending: _featuredMovies,
              recommendations: _forYouMovies,
              continueWatching: _continueWatchingShows),
          if (soon?.items.firstOrNull?.posterPath case final String poster)
            if (homeImageUrl(poster, 'w342') case final String url) url,
          if (_recentDiary(owner)?.movie?.posterPath case final String poster)
            if (homeImageUrl(poster, 'w185') case final String url) url,
        };
        await Future.wait(urls.map((url) =>
            precacheImage(CachedNetworkImageProvider(url), context)
                .catchError((Object _) {})));
      },
    );
  }

  void _scheduleRecommendationVisibilityCheck() {
    if (_recommendationVisibilityCheckScheduled || !mounted) return;
    _recommendationVisibilityCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _recommendationVisibilityCheckScheduled = false;
      if (!mounted ||
          StartupProjectionScope.maybeOf(context)?.covering == true ||
          _forYouMovies.isEmpty ||
          ModalRoute.of(context)?.isCurrent == false ||
          !TickerMode.valuesOf(context).enabled) {
        return;
      }
      final viewportHeight = MediaQuery.sizeOf(context).height;
      for (var i = 0; i < _forYouPreviewKeys.length; i++) {
        final renderObject =
            _forYouPreviewKeys[i].currentContext?.findRenderObject();
        if (renderObject is! RenderBox || !renderObject.attached) continue;
        RenderObject? ancestor = renderObject;
        var offstage = false;
        while (ancestor != null) {
          if (ancestor is RenderOffstage && ancestor.offstage) {
            offstage = true;
            break;
          }
          ancestor = ancestor.parent;
        }
        if (offstage) continue;
        final top = renderObject.localToGlobal(Offset.zero).dy;
        final bottom = top + renderObject.size.height;
        final visibleHeight =
            (bottom.clamp(0.0, viewportHeight) - top.clamp(0.0, viewportHeight))
                .clamp(0.0, renderObject.size.height);
        if (visibleHeight >= renderObject.size.height.clamp(0.0, 160.0) * .25) {
          unawaited(_trackRecommendationImpression(i));
        }
      }
    });
  }

  Future<void> _trackRecommendationImpression(int position) async {
    if (position < 0 || position >= _forYouMovies.length) return;
    await context.read<AnalyticsController>().recommendationImpression(
          attribution:
              _recommendationAttribution(_forYouMovies[position], position),
        );
  }

  Future<void> _openRecommendation(MovieShort movie, int position) async {
    final attribution = _recommendationAttribution(movie, position);
    await context.read<AnalyticsController>().recommendationOpened(
          attribution: attribution,
        );
    if (mounted) {
      context.push(
        movie.isShow
            ? showDetailPath(movie.id,
                source: DetailSource.justForYou, recommendation: attribution)
            : movieDetailPath(movie.id,
                source: DetailSource.justForYou, recommendation: attribution),
      );
    }
  }

  RecommendationAttribution _recommendationAttribution(
      MovieShort movie, int position) {
    final hideRatings = !movie.isShow &&
        (context.read<MovieRatingPrivacy?>()?.hides(movie.id) ?? false);
    return RecommendationAttribution.forPersonalisedMovie(movie,
        position: position, hideFriendRatings: hideRatings);
  }

  bool _hasWatchedRecommendation(MovieShort movie) {
    if (movie.previouslyWatched) return true;
    final user = context.read<AuthProvider>().dbUser;
    if (!movie.isShow) return user?.isMovieWatched(movie.id) ?? false;
    return user?.watchedShows?.any((row) =>
            row is Map &&
            row['removed'] != true &&
            int.tryParse('${row['showId']}') == movie.id) ??
        false;
  }

  Future<void> _markMovieNotInterested(MovieShort movie) async {
    final messenger = ScaffoldMessenger.of(context);
    final user = context.read<AuthProvider>().dbUser;
    if (user == null) return;
    final session = _home.session;
    bool current() => mounted && _home.ownsSession(session);

    final originalIndex = _forYouMovies.indexWhere(
      (item) => item.homeKey == movie.homeKey,
    );
    if (originalIndex < 0) return;
    _home.removeRecommendation(movie.homeKey);

    try {
      await RecommendationService.markMovieNotInterested(user.id, movie.id,
          isShow: movie.isShow);
      if (!current()) return;
      messenger
        ..hideCurrentSnackBar()
        ..showFlixieToast(
          FlixieToast(
            type: FlixieToastType.info,
            content: Text('We won\'t recommend ${movie.name} again.'),
            duration: const Duration(seconds: 4),
            persist: false,
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () async {
                if (!current()) return;
                try {
                  await RecommendationService.removeMovieNotInterested(
                    user.id,
                    movie.id,
                    isShow: movie.isShow,
                  );
                  if (current() &&
                      !_forYouMovies
                          .any((item) => item.homeKey == movie.homeKey)) {
                    _home.restoreRecommendation(movie, originalIndex);
                  }
                } catch (error) {
                  logger.e('[HomeScreen] undo not-interested error: $error');
                }
              },
            ),
          ),
        );
    } catch (error) {
      logger.e('[HomeScreen] not-interested error: $error');
      if (!current()) return;
      if (current() &&
          !_forYouMovies.any((item) => item.homeKey == movie.homeKey)) {
        _home.restoreRecommendation(movie, originalIndex);
      }
      messenger.showFlixieToast(
        FlixieToast(
            type: FlixieToastType.error,
            content: const Text('Couldn\'t update recommendations.')),
      );
    }
  }

  Future<void> _refreshRecommendations() async {
    final session = _home.session;
    try {
      if (!await _home.refreshRecommendations() ||
          !mounted ||
          !_home.ownsSession(session)) {
        return;
      }
      _forYouPage.value = 0;
      if (_forYouPageController.hasClients) {
        await _forYouPageController.animateToPage(0,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic);
      }
    } catch (error) {
      logger.w('[HomeScreen] recommendation refresh failed: $error');
      if (mounted && _home.ownsSession(session)) {
        ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
          type: FlixieToastType.error,
          content:
              const Text('Couldn’t refresh your picks. Try again shortly.'),
        ));
      }
    }
  }

  Future<void> _openHomeWatchPlan(
    HomeWatchPlanState state,
    models.User user,
  ) async {
    // The completed-plan recap is a one-time home prompt. The plan itself is
    // still available from Watch Plans; only this personalised home surface is
    // dismissed after it has been opened.
    if (state.type == HomeWatchPlanStateType.recap) {
      await WatchPlanVisibilityStore.closePlan(user.id, state.plan.id);
      if (mounted) {
        _home.watchPlans.removeRecap(user.id, state.plan.id);
      }
    }

    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    await context.push(state.route);
    if (!mounted) return;
    await _preloadInitialWatchPlans(auth.dbUser);
  }

  Future<void> _toggleHeroWatchlist(
    BuildContext context,
    MovieShort movie,
  ) async {
    final authProvider = context.read<AuthProvider>();
    final analytics = context.read<AnalyticsController>();
    final user = authProvider.dbUser;
    if (user == null) {
      context.push(
          (movie.isShow
              ? showDetailPath(movie.id, source: DetailSource.trending)
              : movieDetailPath(movie.id, source: DetailSource.trending)),
          extra: {'title': movie.name, 'poster': movie.poster});
      return;
    }
    final session = _home.session;
    bool current() => mounted && _home.ownsSession(session);
    if (movie.isShow) {
      final key = movie.homeKey;
      if (_watchlistUpdatesInFlight.contains(key)) return;
      final saved = _watchlistMovieIds.contains(key);
      _home.setWatchlistMembership(key, !saved, pending: true);
      try {
        if (saved) {
          await ShowService.removeFromWatchlist(user.id, movie.id);
        } else {
          await ShowService.addToWatchlist(user.id, movie.id);
          if (current()) {
            await AppReviewService.recordMovieInteraction(user.id,
                hasCompletedSetup: user.completedSetup,
                eventId: 'watchlist:show:${movie.id}');
          }
        }
        if (!current()) return;
        final latest = authProvider.dbUser!;
        final entries = [...?latest.displayShows]
          ..removeWhere((entry) => entry is Map && entry['showId'] == movie.id);
        if (!saved) {
          entries.add({
            'showId': movie.id,
            'removed': false,
            'show': {
              'id': movie.id,
              'name': movie.name,
              'posterPath': movie.poster
            }
          });
        }
        if (latest.showWatchlist == null) {
          authProvider.updateCachedUser(latest.copyWith(previewShows: entries));
        } else {
          authProvider.updateUserList(showWatchlist: entries);
        }
        authProvider.markChanged(ActivityArea.watchlist);
      } catch (_) {
        if (current()) _home.setWatchlistMembership(key, saved);
      } finally {
        if (current()) _home.finishWatchlistUpdate(key);
      }
      return;
    }
    final movieId = movie.id;
    if (_watchlistUpdatesInFlight.contains(movieId)) return;
    final inWatchlist = _watchlistMovieIds.contains(movieId);
    _home.setWatchlistMembership(movieId, !inWatchlist, pending: true);
    try {
      WatchlistMovie? added;
      if (inWatchlist) {
        await _watchlistActions.removeFromWatchlist(user.id, movieId);
        if (!current()) return;
        await analytics.watchlistRemoved(
          contentType: 'movie',
          contentId: movieId,
          source: 'home',
        );
      } else {
        added = await _watchlistActions.addToWatchlist(user.id, movieId);
        if (!current()) return;
        await AppReviewService.recordMovieInteraction(user.id,
            hasCompletedSetup: user.completedSetup,
            eventId: 'watchlist:movie:$movieId');
        await analytics.watchlistAdded(
          contentType: 'movie',
          contentId: movieId,
          source: 'home',
        );

        if (!current()) return;
      }
      if (!current()) return;
      _updateSavedMovie(authProvider, movieId, added);
      authProvider.markChanged(ActivityArea.watchlist);
      if (current() && context.mounted) {
        if (!inWatchlist) {
          await showWatchlistSaveFeedback(context,
              owner: user.id,
              movie: WatchlistMovieDetails(
                  id: movie.id,
                  title: movie.name,
                  posterPath: movie.poster,
                  releaseDate: movie.releaseDate),
              isCurrent: current);
          return;
        }
        final messenger = ScaffoldMessenger.of(context);
        messenger
          ..hideCurrentSnackBar()
          ..showFlixieToast(
            FlixieToast(
              type: FlixieToastType.success,
              content: Text(
                inWatchlist
                    ? '${movie.name} removed from your watchlist'
                    : '${movie.name} added to your watchlist',
                style: TextStyle(
                  color:
                      inWatchlist ? context.colors.textPrimary : Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              duration: const Duration(seconds: 2),
              backgroundColor:
                  inWatchlist ? context.colors.surface : context.colors.success,
            ),
          );
      }
    } catch (e) {
      logger.e('[HomeScreen] watchlist toggle error: $e');
      if (current()) {
        _home.setWatchlistMembership(movieId, inWatchlist);
      }
    } finally {
      if (current()) _home.finishWatchlistUpdate(movieId);
    }
  }

  Future<void> _openHeroTrailer(BuildContext context, MovieShort movie) async {
    final source = movie.trailer?.key;
    if (source == null || source.trim().isEmpty) return;
    await showTrailerPlayerSheet(context,
        source: source, title: '${movie.name} trailer');
  }

  Future<void> _openWatchPlanCreation() async {
    final auth = context.read<AuthProvider>();
    final userId = auth.dbUser?.id;
    if (userId == null || userId.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MovieWatchRequestSheet(
        movieId: null,
        movieTitle: null,
        requesterId: userId,
        friends: auth.cachedFriends?.friendships ?? const [],
        onSuccess: () {
          unawaited(WatchPlanVisibilityStore.dismissIntroduction(userId));
          if (mounted) {
            _home.watchPlans.markUsed(userId);
            unawaited(_preloadInitialWatchPlans(auth.dbUser));
          }
        },
        onError: () {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
            type: FlixieToastType.error,
            content: const Text('Could not create the Watch Plan'),
            backgroundColor: context.colors.danger,
          ));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId =
        context.select<AuthProvider, String?>((auth) => auth.dbUser?.id);
    if (userId == null) return const GuestHomeScreen();
    final page = FlixiePageScaffold(
      // Home owns its tablet gutters; avoid adding the shared page gutters twice.
      adaptiveContent: false,
      backgroundColor: context.colors.background,
      appBar: AppBar(
        toolbarHeight: MediaQuery.sizeOf(context).shortestSide >= 600 &&
                MediaQuery.sizeOf(context).width >= 1140 &&
                MediaQuery.textScalerOf(context).scale(1) <= 1.4
            ? 44
            : null,
        backgroundColor: context.colors.background,
        foregroundColor: context.colors.light,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: context.colors.light),
        actionsIconTheme: IconThemeData(color: context.colors.light),
        title: Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
              child: SizedBox(
                  key: _startupWordmarkKey,
                  width: 84,
                  height: 84 / StartupWordmark.aspectRatio,
                  child: Opacity(
                      opacity: _handoffCompleted ? 1 : 0,
                      child: const StartupWordmark(width: 84)))),
          if (MediaQuery.sizeOf(context).width < 1000)
            const PipHeaderCompanion(),
        ]),
        actions: const [
          HomeNotificationAction(),
        ],
      ),
      body: FlixieRefresh(
        color: FlixieColors.primary,
        backgroundColor: context.colors.background,
        onRefresh: _refreshAll,
        child: SingleChildScrollView(
          controller: _homeScrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
              bottom: 16 + MediaQuery.paddingOf(context).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HomeRefreshStatus(
                  secondaryError: _home.secondaryError,
                  onRetry: () async {
                    await context.read<AuthProvider>().retrySession();
                    if (mounted) await _refreshAll();
                  }),
              HomeTabletLayout(
                greeting: _buildGreetingAndPlans(showPlans: false),
                personal: _initialHomeRevealed
                    ? _buildPersonalCue()
                    : const SizedBox.shrink(),
                pickActions: HomePickActions(
                    onPickForMe: () => context.push('/pick-for-us'),
                    onPickTogether: () =>
                        context.push('/pick-for-us?company=friend')),
                discovery: _buildDiscoverySection(),
                continuation: _initialHomeRevealed
                    ? _buildContinuation()
                    : const SizedBox.shrink(),
                curatedLists: _initialHomeRevealed
                    ? Builder(
                        builder: (context) => CuratedListsHomeSection(
                            key: _curatedListsKey,
                            horizontalPadding:
                                HomeTabletLayout.active(context) ? 0 : 16))
                    : const SizedBox.shrink(),
                cinemas: _initialHomeRevealed
                    ? _buildInCinemasSection()
                    : const SizedBox.shrink(),
                plans: _buildTabletPlans(),
                flixiePicks: Builder(
                    builder: (context) => FlixiePicksHomeSection(
                        horizontalPadding:
                            HomeTabletLayout.active(context) ? 0 : 16)),
                picker: HomeJournalShortcuts(
                    onDiary: () => context.push('/profile/diary')),
                footer: const TasteHomeCard(),
                community: _initialHomeRevealed
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                            HomeFriendsSection(
                                key: _friendsKey, userId: userId),
                            HomeCommunitySection(
                                key: _communityKey,
                                userId: userId,
                                previewLimit: 2),
                          ])
                    : const SizedBox.shrink(),
                games: Builder(
                    builder: (context) => HomeTabletLayout.active(context)
                        ? const PipGamesHomeEntry(
                            compact: true, padding: EdgeInsets.zero)
                        : const PipGamesHomeEntry()),
              ),
            ],
          ),
        ),
      ),
    );
    return HomeStartupGate(
      wordmarkKey: _startupWordmarkKey,
      onRevealed: () {
        if (!_initialHomeReveal.isCompleted) _initialHomeReveal.complete();
        if (!_initialHomeRevealed) {
          setState(() => _initialHomeRevealed = true);
        }
        context.read<AuthProvider>().releaseStartupWarmup(userId);
      },
      onCompleted: () {
        if (mounted && !_handoffCompleted) {
          setState(() => _handoffCompleted = true);
        }
      },
      child: page,
    );
  }

  Widget _buildInCinemasSection() => Selector<AuthProvider, String>(
      selector: (_, auth) => auth.dbUser?.watchProviderRegion ?? 'GB',
      builder: (context, region, _) => ListenableBuilder(
          listenable: _home.watchlist,
          builder: (context, _) => Padding(
              padding: HomeTabletLayout.active(context)
                  ? EdgeInsets.zero
                  : const EdgeInsets.symmetric(horizontal: 20),
              child: InCinemasSection(
                  key: _cinemasKey,
                  watchlistChanges: _home.watchlist,
                  onChangeCountry: () => changeHomeCinemaCountry(context),
                  region: region,
                  initialMovies:
                      context.read<AuthProvider>().cachedNowPlaying ?? const [],
                  loadingPlaceholder: const CinemaListSkeleton(),
                  mediaBuilder: (movies) => CinemaList(
                        movies: movies,
                        savedIds: _watchlistMovieIds,
                        pendingIds: _watchlistUpdatesInFlight,
                        onDetails: (movie) => context
                            .push(movieDetailPath(movie.id), extra: {
                          'title': movie.name,
                          'poster': movie.poster
                        }),
                        onSave: (movie) => _toggleHeroWatchlist(context, movie),
                        onTrailer: (movie) => _openHeroTrailer(context, movie),
                      ),
                  savedIds: _watchlistMovieIds,
                  pendingIds: _watchlistUpdatesInFlight,
                  onDetails: (movie) => context.push(movieDetailPath(movie.id),
                      extra: {'title': movie.name, 'poster': movie.poster}),
                  onSave: (movie) => _toggleHeroWatchlist(context, movie),
                  onTrailer: (movie) => _openHeroTrailer(context, movie)))));

  Widget _buildGreetingAndPlans({bool showPlans = true}) =>
      Selector<AuthProvider, models.User?>(
        selector: (_, auth) => auth.dbUser,
        builder: (context, user, _) => ListenableBuilder(
          listenable: _home.watchPlans,
          builder: (context, _) {
            final greetingName = (user?.firstName?.trim().isNotEmpty ?? false)
                ? user!.firstName!.trim()
                : user?.username;
            final selected = user == null
                ? null
                : selectHomeWatchPlanState(_watchPlansToShow, user.id);
            final attention = user == null
                ? 0
                : homeWatchPlanAttentionCount(_watchPlansToShow, user.id);
            return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                      padding: EdgeInsets.only(
                          top: HomeTabletLayout.active(context) ? 0 : 8),
                      child: GreetingHeader(
                        showShortcuts: false,
                        name: greetingName,
                        avatar: user?.avatar,
                        profileBadges: user?.profileBadges ?? const [],
                        requestCount: attention,
                        onSearch: () => context.push('/search'),
                        onWatchlist: () => context.go('/watchlist'),
                        onInvite: () => context.go('/social'),
                        onRequests: () => context.push('/plans'),
                      )),
                  if (!showPlans && attention > 0)
                    Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.event_available_outlined),
                            title: Text(
                                '$attention ${attention == 1 ? 'plan needs' : 'plans need'} your attention'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push('/plans'))),
                  if (showPlans)
                    _buildUpcomingWatchPlanSection(context, user,
                        selectedState: selected, suppressEmptyState: false),
                ]);
          },
        ),
      );

  Widget _buildTabletPlans() => ListenableBuilder(
      listenable: _home.watchPlans,
      builder: (context, _) {
        final user = context.watch<AuthProvider>().dbUser;
        final cache = context.watch<WatchRequestCache?>();
        if (user != null && cache != null) {
          return HomeWatchPlansCarousel(
              key: ValueKey(user.id),
              onCreate: _openWatchPlanCreation,
              horizontalPadding: HomeTabletLayout.active(context) ? 0 : 16);
        }
        final selected = user == null
            ? null
            : selectHomeWatchPlanState(_watchPlansToShow, user.id);
        if (user != null && selected == null && !_isLoadingWatchPlans) {
          return Padding(
              padding: EdgeInsets.fromLTRB(
                  HomeTabletLayout.active(context) ? 0 : 16,
                  12,
                  HomeTabletLayout.active(context) ? 0 : 16,
                  20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HomeWatchPlansHeading(onCreate: _openWatchPlanCreation),
                    Text('Choose a film to watch with friends.',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: context.colors.light)),
                  ]));
        }
        if (HomeTabletLayout.portrait(context) &&
            (user == null || cache == null)) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HomeSectionHeader(
                    title: 'Watch together',
                    tabletPadding: EdgeInsets.zero,
                    onSeeAll: () => context.push('/plans')),
                if (selected != null && user != null)
                  PortraitHomeWatchPlanCard(
                      state: selected,
                      onOpen: () => _openHomeWatchPlan(selected, user),
                      onCreate: _openWatchPlanCreation),
              ]);
        }
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildUpcomingWatchPlanSection(context, user,
                  selectedState: selected, suppressEmptyState: false),
              if (selected != null)
                Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                            onPressed: _openWatchPlanCreation,
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('New plan')))),
            ]);
      });

  Widget _buildSeasonRatingReminder(BuildContext context) =>
      HomeSeasonRatingReminder(
          key: _seasonRatingReminderKey,
          padding: EdgeInsets.fromLTRB(
              HomeTabletLayout.active(context) ? 0 : 16,
              8,
              HomeTabletLayout.active(context) ? 0 : 16,
              20));

  Widget _buildPersonalCue() => ListenableBuilder(
      listenable: Listenable.merge([_home.latestDiary, _home.continueWatching]),
      builder: (context, _) {
        final lowerContinue =
            context.watch<WatchSoonController?>()?.items.isNotEmpty == true;
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!lowerContinue) _buildSeasonRatingReminder(context),
              HomePersonalSection(
                  loading: _home.latestDiary.value.loading ||
                      _home.continueWatching.value.loading,
                  latestDiary: _recentDiary(_home.userId),
                  continueWatching: _continueWatchingShows,
                  continueWatchingKey: _continueWatchingKey,
                  onRemoveContinue: _removeContinueWatchingShow,
                  onContinue: (show) =>
                      context.push(showDetailPath(show.showId)),
                  onLog: (movie) => _openQuickMarkWatchedSheet(context,
                      movieId: movie.id,
                      movieTitle: movie.title,
                      posterPath: movie.posterPath,
                      isInWatchlist: true,
                      isRewatch: context
                              .read<AuthProvider>()
                              .dbUser
                              ?.isMovieWatched(movie.id) ??
                          false)),
            ]);
      });

  Widget _buildContinuation() => ListenableBuilder(
      listenable: Listenable.merge([_home.latestDiary, _home.continueWatching]),
      builder: (context, _) {
        final userId = context.watch<AuthProvider>().dbUser?.id;
        final soon = context.watch<WatchSoonController?>();
        final diary = _recentDiary(userId);
        final diaryIsLower =
            soon?.items.isNotEmpty == true || _continueWatchingShows.isNotEmpty;
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (soon?.items.isNotEmpty == true)
                _buildSeasonRatingReminder(context),
              _buildContinueWatchingSection(context),
              if (diaryIsLower && diary != null)
                Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    child: HomeDiaryCard(
                        entry: diary,
                        onOpen: () => context.push('/profile/diary'))),
            ]);
      });

  Widget _buildDiscoverySection() => ListenableBuilder(
      listenable: Listenable.merge([
        _home.trending,
        _home.recommendations,
        _home.watchlist,
        TasteInterestChanges.instance
      ]),
      builder: (context, _) {
        _scheduleRecommendationVisibilityCheck();
        final preloadActive = TickerMode.valuesOf(context).enabled;
        return HomeDiscoverySection(
            key: ValueKey('discovery:${_home.userId}'),
            hasPersonalPicks: _forYouMovies.isNotEmpty,
            onTune: _forYouMovies.isEmpty
                ? () => context.push('/tune-your-picks')
                : null,
            forYouRequest:
                TasteInterestChanges.instance.viewerId == _home.userId
                    ? TasteInterestChanges.instance.forYouRequest
                    : 0,
            onChanged: (_) => _scheduleRecommendationVisibilityCheck(),
            onBrowse: _browseDiscovery,
            forYou: (context) => _forYouMovies.isEmpty &&
                    _home.recommendations.value.error != null
                ? ErrorRetryWidget(
                    message: _home.recommendations.value.error!,
                    onRetry: _refreshRecommendations)
                : _forYouMovies.isEmpty && !_isLoadingRecommendations
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            const Text(
                                'Log and rate films and shows to help us find more you’ll love.'),
                            TextButton(
                                onPressed: _refreshRecommendations,
                                child: const Text('Refresh picks'))
                          ])
                    : HomeForYouCarousel(
                        key: ValueKey('for-you:${_home.userId}'),
                        movies: _forYouMovies,
                        onTune: () => context.push('/tune-your-picks'),
                        loading: _isLoadingRecommendations,
                        cardKeys: _forYouPreviewKeys,
                        savedIds: _watchlistMovieIds,
                        pendingIds: _watchlistUpdatesInFlight,
                        watchedIds: {
                          for (final movie in _forYouMovies)
                            if (_hasWatchedRecommendation(movie)) movie.homeKey
                        },
                        onSave: (movie) => _saveRecommendation(movie),
                        onOpen: _openRecommendation,
                        onSeen: _logRecommendation,
                        onNotInterested: _markMovieNotInterested,
                        onPageChanged: (_) =>
                            _scheduleRecommendationVisibilityCheck(),
                        onMore: (movie, index) =>
                            _previewOptions(movie, index, personalised: true)),
            trending: (context) => _heroMovies.isEmpty && _error != null
                ? ErrorRetryWidget(message: _error!, onRetry: _loadAll)
                : _buildCompactTrending(),
            watchlist: (tabContext) => ListenableBuilder(
                listenable: _home.latestDiary,
                builder: (context, child) => HomeSavedFilmRail(
                    key: _savedFilmsKey,
                    embedded: true,
                    active: preloadActive,
                    loading: _home.latestDiary.value.loading)));
      });

  Widget _buildCompactTrending() {
    final session = _home.session;
    return ListenableBuilder(
        listenable: _home.watchlist,
        builder: (context, _) => CompactTrendingCarousel(
            key: ValueKey('compact-trending:${_home.userId}'),
            cinematic: true,
            cachedDetails: MovieCacheService().getMovie,
            loadDetails: context.read<MovieService?>()?.getMovieById,
            movies: _heroMovies,
            loading: _isLoading,
            savedIds: _watchlistMovieIds,
            pendingIds: _watchlistUpdatesInFlight,
            friendActivity: _home.userId == null ? null : _home.friendActivity,
            isCurrent: () => _home.ownsSession(session),
            onPageChanged: (index) {
              unawaited(_initialHomeReveal.future.then((_) {
                if (mounted && _home.ownsSession(session)) {
                  return _home.showHeroPage(index);
                }
              }));
            },
            onFriendsRetry: (movie) =>
                unawaited(_home.retryFriendActivity(movie)),
            onDetails: _openTrending,
            onSave: (movie) => _toggleHeroWatchlist(context, movie),
            onTrailer: (movie) => _openHeroTrailer(context, movie)));
  }

  void _openTrending(MovieShort movie) => context.push(
      movie.isShow
          ? showDetailPath(movie.id, source: DetailSource.trending)
          : movieDetailPath(movie.id, source: DetailSource.trending),
      extra: {'title': movie.name, 'poster': movie.poster});

  Future<void> _saveRecommendation(MovieShort movie) async {
    final position =
        _forYouMovies.indexWhere((m) => m.homeKey == movie.homeKey);
    if (position < 0) return;
    final session = _home.session;
    final saved = _watchlistMovieIds.contains(movie.homeKey);
    if (movie.isShow) {
      await _toggleHeroWatchlist(context, movie);
    } else {
      await _toggleWatchlistState(context,
          movieId: movie.id,
          movieTitle: movie.name,
          posterPath: movie.poster,
          currentlyInWatchlist: saved);
    }
    if (mounted &&
        _home.ownsSession(session) &&
        !saved &&
        _watchlistMovieIds.contains(movie.homeKey)) {
      await context.read<AnalyticsController>().recommendationSaved(
          attribution: _recommendationAttribution(movie, position));
    }
  }

  Future<void> _logRecommendation(MovieShort movie, int position) async {
    if (movie.isShow) {
      await _openRecommendation(movie, position);
      return;
    }
    await _openQuickMarkWatchedSheet(context,
        movieId: movie.id,
        movieTitle: movie.name,
        posterPath: movie.poster,
        isInWatchlist: _watchlistMovieIds.contains(movie.id),
        isRewatch: movie.previouslyWatched ||
            (context.read<AuthProvider>().dbUser?.isMovieWatched(movie.id) ??
                false),
        recommendation: _recommendationAttribution(movie, position));
  }

  Future<void> _previewOptions(MovieShort movie, int position,
      {bool personalised = false}) async {
    final session = _home.session;
    final saved =
        _watchlistMovieIds.contains(movie.isShow ? -movie.id : movie.id);
    final action = await showFlixiePromptSheet<String>(
        context: context,
        builder: (sheetContext) =>
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(movie.name, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              for (final choice in <(String, String, IconData)>[
                (
                  'details',
                  movie.isShow ? 'Show details' : 'Film details',
                  Icons.info_outline
                ),
                (
                  'save',
                  saved ? 'Remove from watchlist' : 'Save to watchlist',
                  Icons.bookmark_outline
                ),
                if (!movie.isShow)
                  (
                    'log',
                    personalised ? 'Already seen' : 'Log watch',
                    Icons.check
                  ),
                ('trailer', 'Watch trailer', Icons.play_arrow_outlined),
                if (personalised)
                  ('hide', 'Not interested', Icons.visibility_off_outlined),
              ])
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(choice.$3),
                    title: Text(choice.$2),
                    onTap: () => Navigator.pop(sheetContext, choice.$1)),
            ]));
    if (!mounted || !_home.ownsSession(session)) return;
    switch (action) {
      case 'details':
        if (personalised) {
          await _openRecommendation(movie, position);
        } else {
          _openTrending(movie);
        }
      case 'save':
        if (personalised) {
          await _saveRecommendation(movie);
        } else if (movie.isShow) {
          await _toggleHeroWatchlist(context, movie);
        } else {
          await _toggleWatchlistState(context,
              movieId: movie.id,
              movieTitle: movie.name,
              posterPath: movie.poster,
              currentlyInWatchlist: saved);
          if (mounted &&
              personalised &&
              !saved &&
              _watchlistMovieIds.contains(movie.id)) {
            await context.read<AnalyticsController>().recommendationSaved(
                attribution: _recommendationAttribution(movie, position));
          }
        }
      case 'log':
        await _openQuickMarkWatchedSheet(context,
            movieId: movie.id,
            movieTitle: movie.name,
            posterPath: movie.poster,
            isInWatchlist: saved,
            isRewatch: movie.previouslyWatched ||
                (context
                        .read<AuthProvider>()
                        .dbUser
                        ?.isMovieWatched(movie.id) ??
                    false),
            recommendation: personalised
                ? _recommendationAttribution(movie, position)
                : null);
      case 'trailer':
        await _openHeroTrailer(context, movie);
      case 'hide':
        await _markMovieNotInterested(movie);
    }
  }

  Future<void> _browseDiscovery(HomeDiscoveryTab tab) async {
    if (tab == HomeDiscoveryTab.watchlist) {
      context.go('/watchlist');
      return;
    }
    final session = _home.session;
    if (tab == HomeDiscoveryTab.trending) unawaited(_home.showHeroPage(0));
    // Keep the rich cards and their existing reasons, social evidence and actions.
    // The sheet closes before an action opens another flow on Home's navigator.
    await showFlixiePromptSheet<void>(
        context: context,
        maxHeightFraction: .9,
        builder: (sheetContext) {
          void close() => Navigator.of(sheetContext).pop();
          return ListenableBuilder(
              listenable: Listenable.merge([
                _home.trending,
                _home.recommendations,
                _home.watchlist,
                TasteInterestChanges.instance
              ]),
              builder: (browseContext, child) => !_home.ownsSession(session)
                  ? TextButton(
                      onPressed: close, child: const Text('Return to Home'))
                  : tab == HomeDiscoveryTab.forYou
                      ? _buildBecauseYouRatedSection(context,
                          beforeAction: close)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                              Text('Trending now',
                                  style:
                                      Theme.of(context).textTheme.titleLarge),
                              const SizedBox(height: 16),
                              _buildHeroCarousel(context, _heroMovies,
                                  beforeAction: close),
                            ]));
        });
  }

  Widget _buildContinueWatchingSection(BuildContext context) {
    final soon = context.watch<WatchSoonController?>();
    // The personal cue owns all progress access when TV leads Home.
    if (soon?.items.isNotEmpty != true) return const SizedBox.shrink();
    final shows = _continueWatchingShows;
    if (_home.continueWatching.value.loading &&
        _continueWatchingShows.isEmpty) {
      return _buildPosterRailLoadingState('Continue Watching');
    }
    if (shows.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ContinueWatchingCarousel(
        key: _continueWatchingKey,
        heading: 'Continue Watching',
        contentPadding: HomeTabletLayout.active(context)
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(horizontal: 16),
        shows: shows,
        onTap: (show) => context.push(showDetailPath(show.showId)),
        onRemove: _removeContinueWatchingShow,
      ),
    );
  }

  Future<void> _removeContinueWatchingShow(ContinueWatchingShow show) async {
    final userId = context.read<AuthProvider>().dbUser?.id;
    if (userId == null) return;
    final session = _home.session;
    bool current() => mounted && _home.ownsSession(session);
    final index = _continueWatchingShows.indexWhere(
      (item) => item.showId == show.showId,
    );
    if (index < 0) return;

    _home.removeContinueWatching(show.showId);
    try {
      await ShowService.dismissContinueWatching(userId, show.showId);
      if (!mounted || !current()) return;
      _home.confirmContinueWatchingRemoval(show.showId);
      ScaffoldMessenger.of(context).showFlixieToast(
        FlixieToast(
            type: FlixieToastType.success,
            content: Text('${show.name} removed from Continue Watching')),
      );
    } catch (_) {
      if (!mounted || !current()) return;
      _home.restoreContinueWatching(show, index);
      ScaffoldMessenger.of(context).showFlixieToast(
        FlixieToast(
            type: FlixieToastType.error,
            content: const Text('Could not remove that show right now')),
      );
    }
  }

  // ── Hero carousel ──────────────────────────────────────────────────────────

  Widget _buildHeroCarousel(BuildContext context, List<MovieShort> movies,
          {VoidCallback? beforeAction}) =>
      ListenableBuilder(
          listenable: _home.watchlist,
          builder: (context, _) => TrendingCarousel(
              key: ValueKey(_home.userId),
              movies: movies,
              friendActivity:
                  _home.userId == null ? null : _home.friendActivity,
              onPageChanged: (index) {
                if (_initialHomeRevealed) unawaited(_home.showHeroPage(index));
              },
              onFriendsRetry: (movie) =>
                  unawaited(_home.retryFriendActivity(movie)),
              savedIds: _watchlistMovieIds,
              pendingIds: _watchlistUpdatesInFlight,
              onDetails: (movie) {
                beforeAction?.call();
                context.push(
                    (movie.isShow
                        ? showDetailPath(movie.id,
                            source: DetailSource.trending)
                        : movieDetailPath(movie.id,
                            source: DetailSource.trending)),
                    extra: {'title': movie.name, 'poster': movie.poster});
              },
              onSave: (movie) {
                beforeAction?.call();
                _toggleHeroWatchlist(context, movie);
              },
              onTrailer: (movie) {
                beforeAction?.call();
                _openHeroTrailer(context, movie);
              }));

  Widget _buildBecauseYouRatedSection(BuildContext context,
      {VoidCallback? beforeAction}) {
    if (_isLoadingRecommendations && _forYouMovies.isEmpty) {
      return _buildRecommendationsLoadingState();
    }
    if (_forYouMovies.isEmpty) return const SizedBox.shrink();

    final movies = _forYouMovies.take(10).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
              HomeTabletLayout.active(context) ? 0 : 16, 0, 12, 0),
          child: Row(
            children: [
              Expanded(
                  child: HomeTabletLayout.active(context)
                      ? const Text('Just for you',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800))
                      : const FlixieSectionHeader(title: 'Just for you')),
              IconButton(
                tooltip: 'Reload recommendations',
                onPressed:
                    _isLoadingRecommendations ? null : _refreshRecommendations,
                style: IconButton.styleFrom(
                  foregroundColor: context.colors.primaryText,
                  backgroundColor: FlixieColors.primary.withValues(alpha: 0.14),
                  disabledForegroundColor: context.colors.medium,
                  disabledBackgroundColor:
                      context.colors.surfaceElevated.withValues(alpha: 0.7),
                ),
                icon: _isLoadingRecommendations
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ),
        if (!HomeTabletLayout.active(context))
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Text(
                'Picked from your taste',
                key: ValueKey(_isLoadingRecommendations),
                style: TextStyle(
                  color: context.colors.medium,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        if (_isLoadingRecommendations)
          const RecommendationsLoadingCard()
        else
          SizedBox(
            height: HomeTabletLayout.active(context)
                ? 208
                : PersonalizedRecommendationCard.height,
            child: Padding(
              padding: EdgeInsets.only(
                  left: HomeTabletLayout.active(context) ? 0 : 16),
              child: PageView.builder(
                controller: HomeTabletLayout.portrait(context)
                    ? _portraitForYouPageController
                    : HomeTabletLayout.active(context)
                        ? _tabletForYouPageController
                        : _forYouPageController,
                padEnds: false,
                itemCount: movies.length,
                onPageChanged: (index) {
                  _forYouPage.value = index;
                  _trackRecommendationImpression(index);
                },
                itemBuilder: (context, index) {
                  final movie = movies[index];
                  final isBookmarked = _watchlistMovieIds.contains(
                    movie.homeKey,
                  );
                  final isPreviouslyWatched = _hasWatchedRecommendation(movie);
                  final reasons = isPreviouslyWatched &&
                          !movie.recommendationReasons.any(
                            (reason) =>
                                reason.toLowerCase().contains('rewatch'),
                          )
                      ? [
                          'You\'ve watched this before - it may be worth a rewatch',
                          ...movie.recommendationReasons,
                        ]
                      : movie.recommendationReasons;
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: PersonalizedRecommendationCard(
                      movie: movie,
                      reasons: reasons,
                      isBookmarked: isBookmarked,
                      isBookmarkUpdating:
                          _watchlistUpdatesInFlight.contains(movie.homeKey),
                      isPreviouslyWatched: isPreviouslyWatched,
                      onTap: () {
                        beforeAction?.call();
                        _openRecommendation(movie, index);
                      },
                      onBookmarkTap: () async {
                        beforeAction?.call();
                        await _saveRecommendation(movie);
                      },
                      onMarkWatched: () {
                        beforeAction?.call();
                        _logRecommendation(movie, index);
                      },
                      onNotInterested: () {
                        beforeAction?.call();
                        _markMovieNotInterested(movie);
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        if (!_isLoadingRecommendations && movies.length > 1) ...[
          const SizedBox(height: 12),
          ValueListenableBuilder<int>(
            valueListenable: _forYouPage,
            builder: (context, page, _) => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                movies.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: index == page ? 22 : 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: index == page
                        ? FlixieColors.primary
                        : context.colors.mediumShade.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildRecommendationsLoadingState() => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeSectionHeader(title: 'Just for you'),
          RecommendationsLoadingCard(),
          SizedBox(height: 20),
        ],
      );

  Widget _buildUpcomingWatchPlanSection(BuildContext context, models.User? user,
          {required HomeWatchPlanState? selectedState,
          required bool suppressEmptyState}) =>
      user != null && context.watch<WatchRequestCache?>() != null
          ? HomeWatchPlansCarousel(key: ValueKey(user.id))
          : _buildEarlierUpcomingWatchPlanSection(context, user,
              selectedState: selectedState,
              suppressEmptyState: suppressEmptyState);

  Widget _buildEarlierUpcomingWatchPlanSection(
    BuildContext context,
    models.User? user, {
    required HomeWatchPlanState? selectedState,
    required bool suppressEmptyState,
  }) {
    final plans = _watchPlansToShow;
    if (plans.isNotEmpty && !_tracedPlanFrame) {
      _tracedPlanFrame = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          StartupTrace.mark('home.plans.first-frame', {'count': plans.length});
        }
      });
    }
    if (_isLoadingWatchPlans && plans.isEmpty && user != null) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeSectionHeader(title: 'Watch together'),
          SizedBox(height: 8),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: SkeletonBox(
              width: double.infinity,
              height: 116,
              borderRadius: 18,
            ),
          ),
          SizedBox(height: 16),
        ],
      );
    }
    if (user == null || suppressEmptyState) {
      return const SizedBox.shrink();
    }
    if (selectedState == null) {
      // Creation is always available from the quick action. Do not reserve a
      // full home section when there is no live plan to return to.
      return const SizedBox.shrink();
    }
    final carouselStates = homeWatchPlanStates(plans, user.id).take(5).toList(
          growable: false,
        );
    if (carouselStates.isEmpty) return const SizedBox.shrink();
    if (_watchPlansPage.value >= carouselStates.length) {
      _watchPlansPage.value = 0;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          title: 'Watch together',
          onSeeAll: () => context.push('/plans'),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final layout = HomeWatchPlanLayout(
                screen: MediaQuery.sizeOf(context),
                width: constraints.maxWidth,
                count: carouselStates.length);
            if (layout.stacked) {
              return HomeWatchPlanColumn(
                states: carouselStates,
                onOpen: (state) => _openHomeWatchPlan(state, user),
              );
            }
            // Every plan uses the current contextual card, with a next-card
            // preview that makes the horizontal carousel discoverable.
            final cardWidth = layout.cardWidth;
            final heightSignature = [
              cardWidth.toStringAsFixed(1),
              MediaQuery.textScalerOf(context).scale(1).toStringAsFixed(2),
              ...carouselStates.map(
                (state) => [
                  state.plan.id,
                  state.type.name,
                  state.eyebrow,
                  state.title,
                  state.supportingText,
                  state.actionLabel,
                ].join('|'),
              ),
            ].join(':');
            if (_watchPlansHeightSignature != heightSignature) {
              _watchPlansHeightSignature = heightSignature;
              _watchPlansCardHeight.value = null;
            }
            return ValueListenableBuilder<double?>(
              valueListenable: _watchPlansCardHeight,
              builder: (context, tallestCardHeight, _) => Column(
                children: [
                  NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification is ScrollUpdateNotification &&
                          carouselStates.length > 1) {
                        final page =
                            (notification.metrics.pixels / layout.itemExtent)
                                .round()
                                .clamp(0, layout.pageCount - 1);
                        if (_watchPlansPage.value != page) {
                          _watchPlansPage.value = page;
                        }
                      }
                      return false;
                    },
                    child: SingleChildScrollView(
                      controller: _watchPlansScrollController,
                      physics:
                          WatchPlanSnapPhysics(itemExtent: layout.itemExtent),
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(horizontal: layout.padding),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var index = 0;
                              index < carouselStates.length;
                              index++) ...[
                            if (index > 0) const SizedBox(width: 12),
                            SizedBox(
                              width: cardWidth,
                              child: _WatchPlanCardHeightReporter(
                                onHeightChanged: (height) {
                                  final current = _watchPlansCardHeight.value;
                                  if (current == null || height > current) {
                                    _watchPlansCardHeight.value = height;
                                  }
                                },
                                child: HomeWatchPlanCard(
                                  state: carouselStates[index],
                                  onOpen: () => _openHomeWatchPlan(
                                    carouselStates[index],
                                    user,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          if (layout.trailingSpace > 0)
                            SizedBox(width: layout.trailingSpace),
                        ],
                      ),
                    ),
                  ),
                  if (layout.pageCount > 1) ...[
                    const SizedBox(height: 10),
                    ValueListenableBuilder<int>(
                      valueListenable: _watchPlansPage,
                      builder: (context, page, _) => Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          layout.pageCount,
                          (index) => AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: index == page ? 20 : 7,
                            height: 7,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: index == page
                                  ? FlixieColors.primary
                                  : context.colors.medium
                                      .withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 6),
      ],
    );
  }

  Widget _buildPosterRailLoadingState(String title) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeSectionHeader(title: title),
          const SizedBox(height: 12),
          SizedBox(
              height: 164,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: 4,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, __) => const SkeletonBox(
                    width: 110, height: 148, borderRadius: 11),
              )),
          const SizedBox(height: 14),
        ],
      );

  // Never publish a bounded preview as a complete saved collection.
  void _updateSavedMovie(AuthProvider auth, int id, [WatchlistMovie? added]) {
    final user = auth.dbUser!;
    final rows = [
      if (added != null) added,
      ...?user.displayMovies?.where((row) => row.movieId != id),
    ];
    if (user.movieWatchlist == null) {
      auth.updateCachedUser(
          user.copyWith(previewMovies: rows.take(25).toList()));
    } else {
      auth.updateUserList(movieWatchlist: rows);
    }
  }

  Future<void> _toggleWatchlistState(
    BuildContext context, {
    required int movieId,
    required String movieTitle,
    required String? posterPath,
    required bool currentlyInWatchlist,
    bool offerUndo = true,
  }) async {
    final auth = context.read<AuthProvider>();
    final analytics = context.read<AnalyticsController>();
    final userId = auth.dbUser?.id;
    if (userId == null) return;
    final session = _home.session;
    bool current() => mounted && _home.ownsSession(session);

    if (_watchlistUpdatesInFlight.contains(movieId)) return;
    _home.setWatchlistMembership(movieId, _watchlistMovieIds.contains(movieId),
        pending: true);
    try {
      currentlyInWatchlist = await _home.savedMovie(movieId);
    } catch (_) {
      if (!context.mounted || !current()) return;
      _home.finishWatchlistUpdate(movieId);
      ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
        type: FlixieToastType.error,
        content: const Text('Couldn’t load your watchlist. Try again.'),
      ));
      return;
    }
    if (!context.mounted || !current()) return;
    final messenger = ScaffoldMessenger.of(context);
    _home.setWatchlistMembership(movieId, !currentlyInWatchlist, pending: true);
    try {
      if (currentlyInWatchlist) {
        await _watchlistActions.removeFromWatchlist(userId, movieId);
        if (!current()) return;
        await analytics.watchlistRemoved(
          contentType: 'movie',
          contentId: movieId,
          source: 'home',
        );
        if (!current()) return;
        _updateSavedMovie(auth, movieId);
      } else {
        await _watchlistActions.addToWatchlist(userId, movieId);
        if (!current()) return;
        await analytics.watchlistAdded(
          contentType: 'movie',
          contentId: movieId,
          source: 'home',
        );
        final now = DateTime.now().toIso8601String();
        if (!current()) return;
        _updateSavedMovie(
            auth,
            movieId,
            WatchlistMovie(
              id: 'local-$movieId-$now',
              userId: userId,
              movieId: movieId,
              createdAt: now,
              movie: WatchlistMovieDetails(
                  id: movieId, title: movieTitle, posterPath: posterPath),
            ));
      }
      if (context.mounted && current()) {
        auth.markChanged(ActivityArea.watchlist);
        if (!currentlyInWatchlist) {
          await showWatchlistSaveFeedback(context,
              owner: userId,
              movie: WatchlistMovieDetails(
                  id: movieId, title: movieTitle, posterPath: posterPath),
              isCurrent: current,
              quietAction: offerUndo
                  ? SnackBarAction(
                      label: 'Undo',
                      onPressed: () {
                        if (current() &&
                            !_watchlistUpdatesInFlight.contains(movieId)) {
                          _toggleWatchlistState(context,
                              movieId: movieId,
                              movieTitle: movieTitle,
                              posterPath: posterPath,
                              currentlyInWatchlist: true,
                              offerUndo: false);
                        }
                      })
                  : null);
        } else {
          messenger.showFlixieToast(
            FlixieToast(
              type: FlixieToastType.success,
              content: Text(
                currentlyInWatchlist
                    ? '$movieTitle removed from watchlist'
                    : '$movieTitle added to watchlist',
              ),
              action: offerUndo
                  ? SnackBarAction(
                      label: 'Undo',
                      onPressed: () {
                        if (current() &&
                            !_watchlistUpdatesInFlight.contains(movieId) &&
                            _watchlistMovieIds.contains(movieId) ==
                                !currentlyInWatchlist) {
                          _toggleWatchlistState(context,
                              movieId: movieId,
                              movieTitle: movieTitle,
                              posterPath: posterPath,
                              currentlyInWatchlist: !currentlyInWatchlist,
                              offerUndo: false);
                        }
                      })
                  : null,
            ),
          );
        }
      }
    } catch (e) {
      logger.w('[HomeScreen] watchlist toggle failed: $e');
      if (current()) {
        _home.setWatchlistMembership(movieId, currentlyInWatchlist);
        messenger.showFlixieToast(
          FlixieToast(
              type: FlixieToastType.error,
              content: const Text('Could not update watchlist right now')),
        );
      }
    } finally {
      if (current()) {
        _home.finishWatchlistUpdate(movieId);
      }
    }
  }

  Future<void> _openQuickMarkWatchedSheet(
    BuildContext context, {
    required int movieId,
    required String movieTitle,
    String? posterPath,
    required bool isInWatchlist,
    bool isRewatch = false,
    RecommendationAttribution? recommendation,
  }) async {
    final auth = context.read<AuthProvider>();
    final analytics = context.read<AnalyticsController>();
    final userId = auth.dbUser?.id;
    if (userId == null) return;
    var writeReview = false;
    var watchSaved = false;
    MovieWatchEntry? committedWatch;
    var details = const WatchLogDetails();
    String? reviewWatchEntryId, reviewWatchedAt;
    double? reviewRating;
    bool? reviewRecommended;
    final draftId = const Uuid().v4();

    await showMovieWatchLogSheet<void>(
      context: context,
      movieId: movieId,
      movieTitle: movieTitle,
      builder: (_) => RewatchLogSheet(
        onDetailsChanged: (value) => details = value,
        isRewatch: isRewatch,
        showReviewOption: true,
        onReviewSelected: (selected) => writeReview = selected,
        onSubmit: ({
          required watchedAt,
          required rating,
          required recommended,
          required notes,
        }) async {
          reviewRating = rating;
          reviewRecommended = recommended;

          if (!mounted || auth.dbUser?.id != userId) {
            throw StateError('Your account changed.');
          }
          final savedWatch = await _watchlistActions.logMovieWatch(
            userId,
            LogMovieWatchRequest(
              draftId: draftId,
              watchedAtCinema: details.watchedAtCinema,
              movieId: movieId,
              watchedAt: watchedAt,
              rating: rating,
              recommended: recommended,
              notes: notes,
            ),
          );
          committedWatch = savedWatch;
          watchSaved = true;
          if (!mounted || !context.mounted || auth.dbUser?.id != userId) return;
          context.read<WatchSoonController?>()?.watchLogged(movieId);
          reviewWatchEntryId = savedWatch.id;
          reviewWatchedAt = savedWatch.watchedAt;
          try {
            await analytics.watchLogged(
              contentType: 'movie',
              contentId: movieId,
              source: recommendation?.source ?? 'home',
              recommended: recommended,
              recommendation: recommendation,
            );
            if (recommendation != null) {
              await analytics.recommendationWatched(
                attribution: recommendation,
              );
            }
            if (rating != null) {
              await analytics.ratingAdded(
                contentType: 'movie',
                contentId: movieId,
                source: recommendation?.source ?? 'home',
                recommendation: recommendation,
              );
            }
            if (isInWatchlist) {
              await _watchlistActions.removeFromWatchlist(userId, movieId);
              await analytics.watchlistRemoved(
                contentType: 'movie',
                contentId: movieId,
                source: 'home',
              );
              await analytics.movieRemovedFromWatchlist();
              if (!mounted || auth.dbUser?.id != userId) return;
              _updateSavedMovie(auth, movieId);
            }
          } catch (error, stackTrace) {
            logger.w('Watch saved; follow-up update unavailable.',
                error: error, stackTrace: stackTrace);
          }
          if (!mounted || !context.mounted || auth.dbUser?.id != userId) return;
          watchSaved = true;
          RecommendationService.invalidateCache(userId: userId);
          auth.markWatchLogged(libraryUpdated: false);
          if (mounted) {
            _home.removeRecommendation(movieId);
            _home.setWatchlistMembership(movieId, false);
            if (_forYouMovies.isEmpty) {
              _forYouPage.value = 0;
            } else {
              _forYouPage.value = _forYouPage.value.clamp(
                0,
                _forYouMovies.length - 1,
              );
            }
          }
        },
      ),
    );

    if (!mounted ||
        !context.mounted ||
        !watchSaved ||
        auth.dbUser?.id != userId) {
      return;
    }
    if (writeReview) {
      await showModalBottomSheet<Review>(
        context: this.context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => WriteReviewSheet(
          movieId: movieId,
          mediaTitle: movieTitle,
          mediaPoster: posterPath,
          initialWatchedAt: reviewWatchedAt,
          watchEntryId: reviewWatchEntryId,
          userId: userId,
          initialRating: reviewRating,
          initialRecommended: reviewRecommended,
          onSubmitted: (_) {
            auth.invalidateCachedReviews();
            auth.markChanged(ActivityArea.recommendations);
          },
        ),
      );
    }
    if (!mounted || !context.mounted || auth.dbUser?.id != userId) return;
    if (committedWatch != null) {
      await showWatchLogFeedback(context,
          entry: committedWatch!,
          title: movieTitle,
          posterPath: posterPath,
          isCurrent: () => mounted && auth.dbUser?.id == userId,
          allowGuidance: !writeReview);
    }
  }
}

class _WatchPlanCardHeightReporter extends StatefulWidget {
  const _WatchPlanCardHeightReporter({
    required this.child,
    required this.onHeightChanged,
  });

  final Widget child;
  final ValueChanged<double> onHeightChanged;

  @override
  State<_WatchPlanCardHeightReporter> createState() =>
      _WatchPlanCardHeightReporterState();
}

class _WatchPlanCardHeightReporterState
    extends State<_WatchPlanCardHeightReporter> {
  final GlobalKey _childKey = GlobalKey();
  bool _reportScheduled = false;

  @override
  Widget build(BuildContext context) {
    if (!_reportScheduled) {
      _reportScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _reportScheduled = false;
        if (!mounted) return;
        final renderObject = _childKey.currentContext?.findRenderObject();
        if (renderObject is RenderBox && renderObject.hasSize) {
          widget.onHeightChanged(renderObject.size.height);
        }
      });
    }
    return KeyedSubtree(key: _childKey, child: widget.child);
  }
}

/// Settles each plan at the viewport centre while retaining intrinsic card height.
class WatchPlanSnapPhysics extends ScrollPhysics {
  const WatchPlanSnapPhysics({required this.itemExtent, super.parent});
  final double itemExtent;

  @override
  WatchPlanSnapPhysics applyTo(ScrollPhysics? ancestor) => WatchPlanSnapPhysics(
      itemExtent: itemExtent, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
      ScrollMetrics position, double velocity) {
    if ((velocity <= 0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    var page = position.pixels / itemExtent;
    if (velocity < -tolerance.velocity) {
      page -= 0.5;
    } else if (velocity > tolerance.velocity) {
      page += 0.5;
    }
    final target = (page.round() * itemExtent)
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();
    if ((target - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(spring, position.pixels, target, velocity,
        tolerance: tolerance);
  }

  @override
  bool get allowImplicitScrolling => false;
}
