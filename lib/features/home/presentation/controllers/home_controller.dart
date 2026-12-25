import 'package:flixie_app/features/recommendations/models/endorsement_changes.dart';
import 'dart:async';
import 'package:flixie_app/features/taste/models/taste_interest_changes.dart';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/auth/startup_trace.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/features/home/data/home_data_service.dart';
import 'package:flixie_app/features/home/data/home_trending_store.dart';
import 'package:flixie_app/features/home/data/recommendation_service.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'package:flixie_app/models/friend_media_interaction.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watch_request.dart';
import '../models/home_section.dart';
import 'home_watch_plans_controller.dart';
import '../../data/continue_watching_store.dart';

/// Home data ownership. Widgets subscribe to individual sections, not this owner.
class HomeController {
  HomeController({
    required AuthProvider auth,
    required this.watchPlans,
    HomeDataService service = const HomeDataService(),
    this.onTrendingReady,
    this.firstHomeReveal,
    ContinueWatchingStore? continueStore,
  })  : _auth = auth,
        _continueStore = continueStore ?? ContinueWatchingStore.shared,
        _service = service {
    _userId = auth.dbUser?.id;
    _trendingScope = _scopeFor(auth.dbUser);
    watchPlans.selectUser(_userId);
    _lastActivityVersion = auth.activityVersion;
    final snapshot = _sessionSnapshot;
    if (snapshot != null &&
        snapshot.userId == _userId &&
        snapshot.trendingScope == _trendingScope) {
      trending.update(data: snapshot.trending, loading: false);
      recommendations.update(data: snapshot.recommendations);
      continueWatching.update(
          data: snapshot.continueWatching
              .map((show) => show.asCached())
              .toList());
      latestDiary.value = HomeSectionState(snapshot.latestDiary);
      watchlist.update(data: HomeWatchlistState(ids: snapshot.watchlist));
      for (final entry in snapshot.friends.entries) {
        _loadedFriendIds.add(entry.key);
        friendActivity(entry.key).update(data: entry.value, loading: false);
      }
      watchPlans.restore(
          snapshot.plans, snapshot.responseCount, snapshot.hasUsedPlans);
      _lastActivityVersion = snapshot.activityVersion;
      _snapshotIncomplete = snapshot.incomplete;
      secondaryError.value = snapshot.secondaryError;
      _restored = true;
      _appliedTasteRevision = snapshot.tasteRevision;
    } else if (_userId != null && auth.cachedTrending?.isNotEmpty == true) {
      // Auth bootstrap owns this account-scoped cache; refresh without blanking it.
      trending.update(
          data: List.unmodifiable(auth.cachedTrending!), loading: false);
    }
  }

  final Future<void>? firstHomeReveal;
  final AuthProvider _auth;
  final HomeDataService _service;
  final ContinueWatchingStore _continueStore;
  int _continueGeneration = 0;
  bool _continueRestoreStarted = false;
  final _pendingContinueRemovals = <int>{};
  final HomeWatchPlansController watchPlans;
  final void Function(List<MovieShort>, User?)? onTrendingReady;
  final trending = HomeSection<List<MovieShort>>(const [], loading: true);
  final recommendations = HomeSection<List<MovieShort>>(const []);
  final continueWatching = HomeSection<List<ContinueWatchingShow>>(const []);
  final latestDiary = HomeSection<MovieWatchEntry?>(null, loading: true);
  final watchlist = HomeSection<HomeWatchlistState>(HomeWatchlistState());
  final secondaryError = ValueNotifier<String?>(null);
  final _friends = <int, HomeSection<List<FriendMediaInteraction>>>{};
  final _loadedFriendIds = <int>{};
  final _friendLoads = <int, Future<void>>{};
  int _heroIndex = 0;
  static const heroLimit = 20;
  static _HomeSnapshot? _sessionSnapshot;
  bool _disposed = false, _started = false, _restored = false;
  bool _snapshotIncomplete = false;
  bool _trendingIncomplete = false;
  late String _trendingScope;
  static String _scopeFor(User? user) =>
      user == null ? 'guest' : HomeTrendingStore.scope(user);
  int _diaryRequest = 0, _membershipRequest = 0;
  bool _watchlistLoadStarted = false;
  bool _legacyPreview = false;
  String? _userId;
  int _generation = 0, _recommendationsGeneration = 0, _accountVersion = 0;
  int _lastActivityVersion = -1;
  int _appliedTasteRevision = 0;
  String? get userId => _userId;
  ({String? userId, int version}) get session =>
      (userId: _userId, version: _accountVersion);
  bool ownsSession(({String? userId, int version}) token) =>
      !_disposed && session == token && _auth.dbUser?.id == token.userId;

  @visibleForTesting
  static void clearSessionSnapshotForTesting() => _sessionSnapshot = null;

  HomeSection<List<FriendMediaInteraction>> friendActivity(int movieId) =>
      _friends.putIfAbsent(movieId, () => HomeSection(const [], loading: true));
  bool friendActivityLoaded(int movieId) => _loadedFriendIds.contains(movieId);

  Map<int, List<FriendMediaInteraction>> get friendInteractions => {
        for (final id in _loadedFriendIds) id: _friends[id]!.value.data,
      };
  void start() {
    if (_started || _disposed) {
      return;
    }
    _started = true;
    _auth.addListener(_onAuthChanged);
    EndorsementChanges.instance.addListener(_friendshipChanged);
    TasteInterestChanges.instance.addListener(_tasteChanged);
    if (_auth.dbUser?.id != _userId) {
      _onAuthChanged();
    } else if (_restored && _lastActivityVersion != _auth.activityVersion) {
      _onAuthChanged();
    } else if (_restored && _snapshotIncomplete) {
      unawaited(load(showFullLoading: false));
    } else if (_restored) {
      unawaited(watchPlans.load(_auth.dbUser, force: false));
      if (_userId != null) unawaited(refreshContinueWatching());
    } else {
      unawaited(load());
    }
    if (TasteInterestChanges.instance.viewerId == _userId &&
        _appliedTasteRevision != TasteInterestChanges.instance.revision) {
      _tasteChanged();
    }
  }

  void _tasteChanged() {
    if (_disposed ||
        TasteInterestChanges.instance.viewerId != _userId ||
        _auth.dbUser?.id != _userId) {
      return;
    }
    _appliedTasteRevision = TasteInterestChanges.instance.revision;
    _recommendationsGeneration++;
    recommendations.update(loading: false);
    RecommendationService.invalidateCache(userId: _userId);
    unawaited(refreshRecommendations().catchError((Object _) => false));
  }

  void _friendshipChanged() {
    if (_disposed || EndorsementChanges.instance.viewerId != _userId) return;
    _recommendationsGeneration++;
    // Clear immediately, before the replacement request can complete or fail.
    recommendations.update(
        loading: false,
        data: recommendations.value.data
            .map((movie) => movie.friendEndorsements.isEmpty
                ? movie
                : MovieShort.fromJson({
                    ...movie.toJson(),
                    'friendEndorsements': <dynamic>[],
                    'socialBoost': 0,
                  }))
            .toList());
    RecommendationService.invalidateCache(userId: _userId);
    unawaited(refreshRecommendations().catchError((Object _) => false));
  }

  void _onAuthChanged() {
    if (_disposed) {
      return;
    }
    final id = _auth.dbUser?.id;
    if (id != _userId) {
      _selectAccount(id);
      if (id != null) {
        unawaited(load());
      }
      return;
    }
    final scope = _scopeFor(_auth.dbUser);
    if (scope != _trendingScope) {
      _trendingScope = scope;
      trending.update(data: const [], loading: true, clearError: true);
      unawaited(_loadTrending(_generation, id, refresh: true));
    }
    final activity = _auth.activityVersion;
    if (id == null || activity == _lastActivityVersion) {
      return;
    }
    final previous = _lastActivityVersion;
    _lastActivityVersion = activity;
    bool changed(ActivityArea area) => _auth.revisionFor(area) > previous;
    if (changed(ActivityArea.showProgress)) {
      _invalidateContinueWatching();
      unawaited(refreshContinueWatching());
    }
    if (changed(ActivityArea.plans)) {
      unawaited(watchPlans.load(_auth.dbUser, force: true));
    }
    final picks = changed(ActivityArea.recommendations);
    if (picks) RecommendationService.invalidateCache(userId: id);
    final reloadProfile = changed(ActivityArea.profile) &&
        !_auth.activityIncludesRefreshedProfile;
    unawaited(_refreshActivity(id, _generation,
        profile: reloadProfile,
        diary: changed(ActivityArea.diary),
        picks: picks,
        membership: changed(ActivityArea.watchlist)));
  }

  Future<void> _refreshActivity(String id, int generation,
      {required bool profile,
      required bool diary,
      required bool picks,
      required bool membership}) async {
    if (profile) await _auth.refreshUserData();
    if (!_current(generation, id) || !(diary || picks || membership)) return;
    await _loadSecondary(_auth.dbUser, generation,
        refresh: true,
        loadDiary: diary,
        loadPicks: picks,
        loadMembership: membership &&
            !(watchlist.value.data.pending.isNotEmpty &&
                !profile &&
                !_auth.activityIncludesRefreshedProfile),
        reuseMembership: true);
  }

  void _selectAccount(String? id) {
    final previous = _userId;
    _continueGeneration++;
    _continueRestoreStarted = false;
    _pendingContinueRemovals.clear();
    if (previous != null) unawaited(_continueStore.clear(previous));
    _generation++;
    _recommendationsGeneration++;
    _accountVersion++;
    _userId = id;
    _trendingScope = _scopeFor(_auth.dbUser);
    _trendingIncomplete = false;
    _watchlistLoadStarted = false;
    _legacyPreview = false;
    _lastActivityVersion = _auth.activityVersion;
    _sessionSnapshot = null;
    _loadedFriendIds.clear();
    _friendLoads.clear();
    trending.update(data: const [], loading: id != null, clearError: true);
    recommendations.update(data: const [], loading: false, clearError: true);
    continueWatching.update(data: const [], loading: false, clearError: true);
    latestDiary.value = const HomeSectionState(null);
    watchlist.update(
        data: HomeWatchlistState(), loading: false, clearError: true);
    for (final section in _friends.values) {
      section.update(data: const [], loading: true, clearError: true);
    }
    secondaryError.value = null;
    watchPlans.selectUser(id);
  }

  bool _current(int generation, String? id) =>
      !_disposed &&
      generation == _generation &&
      _userId == id &&
      _auth.dbUser?.id == id;

  Future<void> load(
      {bool refreshRecommendations = false,
      bool showFullLoading = true,
      bool refreshProfile = true}) async {
    if (_disposed) {
      return;
    }
    final id = _auth.dbUser?.id;
    if (id != _userId) {
      _selectAccount(id);
    }
    final generation = ++_generation;
    if (id != null) unawaited(refreshContinueWatching());
    _loadedFriendIds.clear();
    _friendLoads.clear();
    if (showFullLoading) {
      trending.update(loading: true, clearError: true);
    }
    _lastActivityVersion = _auth.activityVersion;
    unawaited(watchPlans.load(_auth.dbUser,
        force: refreshRecommendations || !showFullLoading));
    unawaited(_loadAfterReveal(generation, id,
        refresh: refreshRecommendations,
        refreshProfile: refreshRecommendations && refreshProfile));
    await _loadTrending(generation, id, refresh: refreshRecommendations);
  }

  int _trendingRequest = 0;
  Future<void> _loadTrending(int generation, String? id,
      {required bool refresh}) async {
    final request = ++_trendingRequest;
    final scope = _trendingScope;
    bool current() => _current(generation, id) && request == _trendingRequest;
    _trendingIncomplete = true;
    if (id != null && trending.value.data.isEmpty) {
      unawaited(_restoreTrending(scope, current));
    }
    try {
      final page = await _service.trending(scope, refresh: refresh);
      if (!current()) return;
      _trendingIncomplete = page.detailsPending;
      final movies = List<MovieShort>.unmodifiable(page.movies);
      trending.update(data: movies, loading: false, clearError: true);
      onTrendingReady?.call(movies, _auth.dbUser);
      if (id != null) {
        unawaited(HomeTrendingStore.write(scope, movies, isCurrent: current));
      }
      if (page.detailsPending) {
        unawaited(_completeTrending(scope, movies, current));
      }
    } catch (error) {
      logger.w('[Home] trending failed: $error');
      if (!current()) {
        return;
      }
      trending.update(
          loading: false,
          error: trending.value.data.isEmpty
              ? 'Couldn\'t load content. Check your connection.'
              : null);
      if (trending.value.data.isNotEmpty) {
        secondaryError.value = 'Couldn’t refresh Home.';
      }
    }
  }

  Future<void> _restoreTrending(String scope, bool Function() current) async {
    final cached = await HomeTrendingStore.read(scope);
    if (cached == null ||
        !current() ||
        !_trendingIncomplete ||
        trending.value.data.isNotEmpty) {
      return;
    }
    trending.update(data: cached, loading: false, clearError: true);
    onTrendingReady?.call(cached, _auth.dbUser);
  }

  Future<void> _completeTrending(
      String scope, List<MovieShort> ranked, bool Function() current) async {
    try {
      final details = await _service.trendingDetails(scope);
      if (!current()) return;
      final byId = {for (final movie in details) movie.homeKey: movie};
      // A change of chart during the follow-up must not reset the visible
      // page, replace a card or attach another movie's trailer.
      final updated = List<MovieShort>.unmodifiable(ranked.map((movie) {
        final detail = byId[movie.homeKey];
        if (detail == null) return movie;
        return MovieShort.fromJson({
          ...movie.toJson(),
          'backdropPath': movie.backdropPath ?? detail.backdropPath,
          'runtime': detail.runtime ?? movie.runtime,
          'genres': detail.genres.isEmpty ? movie.genres : detail.genres,
          'trailer': (detail.trailer ?? movie.trailer)?.toJson(),
          'voteAverage': detail.voteAverage ?? movie.voteAverage,
          'tagline': detail.tagline ?? movie.tagline,
        });
      }));
      _trendingIncomplete =
          ranked.any((movie) => !byId.containsKey(movie.homeKey));
      trending.update(data: updated);
      if (_userId != null) {
        unawaited(HomeTrendingStore.write(scope, updated, isCurrent: current));
      }
    } catch (_) {
      // Keep the preview usable. An incomplete remount can retry.
    }
  }

  Future<void> _loadAfterReveal(int generation, String? id,
      {required bool refresh, required bool refreshProfile}) async {
    latestDiary.update(loading: true);
    recommendations.update(loading: true);
    watchlist.update(loading: true);
    await firstHomeReveal;
    if (!_current(generation, id)) return;
    // Home only needs the account ID, the saved preview and compact membership.
    if (refreshProfile) unawaited(_auth.refreshUserData());
    await _loadSecondary(_auth.dbUser, generation, refresh: refresh);
  }

  Future<void> _loadSecondary(User? user, int generation,
      {required bool refresh,
      bool loadDiary = true,
      bool loadPicks = true,
      bool loadMembership = true,
      bool reuseMembership = false}) async {
    if (user == null) {
      return;
    }
    secondaryError.value = null;
    final recommendationsGeneration =
        loadPicks ? ++_recommendationsGeneration : _recommendationsGeneration;
    final membershipRequest =
        loadMembership ? ++_membershipRequest : _membershipRequest;
    final diaryRequest = loadDiary ? ++_diaryRequest : _diaryRequest;
    Future<void> section<T>(HomeSection<T> state, Future<T> request, T empty,
        {bool Function()? stillCurrent}) async {
      state.update(loading: true, clearError: true);
      bool current() =>
          _current(generation, user.id) && (stillCurrent?.call() ?? true);
      try {
        final value = await request;
        if (current()) {
          state.value = HomeSectionState<T>(value);
        }
      } catch (error) {
        if (!current()) {
          return;
        }
        final denied =
            error is ApiException && [401, 403].contains(error.statusCode);
        if (denied) {
          state.value = HomeSectionState<T>(empty,
              error: 'Some Home sections couldn’t refresh.');
        } else {
          state.update(
              loading: false, error: 'Some Home sections couldn’t refresh.');
        }
        secondaryError.value = 'Some Home sections couldn’t refresh.';
      }
    }

    // An acknowledged save already updated the local membership. Keep pending
    // optimistic edits when reconciling it with an incoming snapshot.
    final bootstrapWatchlist = loadMembership &&
            (reuseMembership ||
                (!_watchlistLoadStarted &&
                    !refresh &&
                    _auth.activityIncludesRefreshedProfile &&
                    watchlist.value.data.pending.isEmpty)) &&
            user.movieWatchlist != null &&
            user.showWatchlist != null
        ? {
            ...user.movieWatchlist!
                .where((item) => item.removed != true)
                .map((item) => item.movieId),
            ...user.showWatchlist!
                .whereType<Map>()
                .where((entry) => entry['removed'] != true)
                .map((entry) => int.tryParse('${entry['showId']}'))
                .whereType<int>()
                .map((id) => -id),
          }
        : null;
    if (loadMembership) {
      _watchlistLoadStarted = true;
      if (user.displayMovies == null) _legacyPreview = true;
    }
    final needsPreview = _legacyPreview && user.movieWatchlist == null;

    await Future.wait([
      if (loadDiary)
        section<MovieWatchEntry?>(
            latestDiary,
            _service.latestDiaryEntry(user.id).then((entry) =>
                entry?.userId == user.id && entry?.removed == false
                    ? entry
                    : null),
            null,
            stillCurrent: () => diaryRequest == _diaryRequest),
      if (loadPicks)
        section(
            recommendations,
            _service
                .recommendations(user.id, refresh: refresh)
                .then((items) => List<MovieShort>.unmodifiable(items.take(20))),
            const <MovieShort>[],
            stillCurrent: () =>
                recommendationsGeneration == _recommendationsGeneration),
      if (loadMembership)
        section(
            watchlist,
            (bootstrapWatchlist == null
                    ? _service.watchlist(user.id,
                        onPreview: !needsPreview
                            ? null
                            : (movies, shows) {
                                final latest = _auth.dbUser;
                                if (!_current(generation, user.id) ||
                                    membershipRequest != _membershipRequest ||
                                    latest == null ||
                                    latest.movieWatchlist != null ||
                                    latest.previewMovies !=
                                        user.previewMovies ||
                                    latest.previewShows != user.previewShows ||
                                    watchlist.value.data.pending.isNotEmpty) {
                                  return;
                                }
                                _auth.updateCachedUser(latest.copyWith(
                                    previewMovies: movies,
                                    previewShows: shows));
                              })
                    : Future.value(bootstrapWatchlist))
                .then((items) {
              final current = watchlist.value.data;
              final ids = {...items};
              // A response must not undo an optimistic edit still in flight.
              for (final id in current.pending) {
                current.ids.contains(id) ? ids.add(id) : ids.remove(id);
              }
              return HomeWatchlistState(ids: ids, pending: current.pending);
            }),
            HomeWatchlistState(),
            stillCurrent: () => membershipRequest == _membershipRequest),
    ]);
    if (_current(generation, user.id)) {
      StartupTrace.mark('home-secondary-complete');
    }
  }

  void _invalidateContinueWatching() {
    _continueGeneration++;
    _service.invalidateContinueWatching();
    if (_userId != null) unawaited(_continueStore.clear(_userId!));
    _continueRestoreStarted = true;
    continueWatching.update(
        data:
            continueWatching.value.data.map((show) => show.asCached()).toList(),
        loading: true);
  }

  Future<void> refreshContinueWatching() async {
    final owner = _userId;
    if (_disposed || owner == null || _auth.dbUser?.id != owner) return;
    final request = ++_continueGeneration;
    bool current() =>
        !_disposed &&
        _userId == owner &&
        _auth.dbUser?.id == owner &&
        request == _continueGeneration;
    continueWatching.update(
        data:
            continueWatching.value.data.map((show) => show.asCached()).toList(),
        loading: true,
        clearError: true);
    var networkResolved = false;
    if (!_continueRestoreStarted) {
      _continueRestoreStarted = true;
      unawaited(StartupTrace.run(
              'continue-watching-cache', () => _continueStore.read(owner))
          .then((items) {
        if (current() &&
            !networkResolved &&
            items != null &&
            continueWatching.value.data.isEmpty) {
          continueWatching.update(
              data: List.unmodifiable(items.where(
                  (show) => !_pendingContinueRemovals.contains(show.showId))));
          StartupTrace.mark(
              'continue-watching-data-ready', {'source': 'cache'});
        }
      }));
    }
    try {
      final items = await StartupTrace.run(
          'continue-watching-read', () => _service.continueWatching(owner));
      if (!current()) return;
      networkResolved = true;
      final visible = List<ContinueWatchingShow>.unmodifiable(items
          .where((show) => !_pendingContinueRemovals.contains(show.showId)));
      continueWatching.update(data: visible, loading: false, clearError: true);
      unawaited(_continueStore.write(owner, visible, isCurrent: current));
      StartupTrace.mark('continue-watching-data-ready', {'source': 'network'});
    } catch (error) {
      if (!current()) return;
      final denied =
          error is ApiException && [401, 403].contains(error.statusCode);
      if (denied) {
        networkResolved = true;
        unawaited(_continueStore.clear(owner));
      }
      continueWatching.update(
          data: denied
              ? const []
              : continueWatching.value.data
                  .map((show) => show.asCached())
                  .toList(),
          loading: false,
          error: 'Continue Watching couldn’t refresh.');
    }
  }

  /// Fetch the visible card and one ahead; revisits share this load's results.
  Future<void> showHeroPage(int index) async {
    if (_disposed || _userId == null) return;
    final movies = trending.value.data.take(heroLimit).toList(growable: false);
    if (movies.isEmpty) return;
    _heroIndex = index.clamp(0, movies.length - 1);
    await Future.wait(movies
        .skip(_heroIndex)
        .take(2)
        .map((movie) => _loadFriend(movie, _userId!, _generation)));
  }

  Future<void> retryFriendActivity(MovieShort movie) async {
    if (_disposed || _userId == null) return;
    _loadedFriendIds.remove(movie.homeKey);
    await _loadFriend(movie, _userId!, _generation);
  }

  Future<void> _loadFriend(MovieShort movie, String id, int generation) {
    if (!_current(generation, id) || _loadedFriendIds.contains(movie.homeKey)) {
      return Future.value();
    }
    final pending = _friendLoads[movie.homeKey];
    if (pending != null) return pending;
    final request = _fetchFriend(movie, id, generation);
    _friendLoads[movie.homeKey] = request;
    return request.whenComplete(() {
      if (identical(_friendLoads[movie.homeKey], request)) {
        _friendLoads.remove(movie.homeKey);
      }
    });
  }

  Future<void> _fetchFriend(MovieShort movie, String id, int generation) async {
    final state = friendActivity(movie.homeKey);
    state.update(loading: true, clearError: true);
    for (var attempt = 0; attempt < 2; attempt++) {
      if (!_current(generation, id)) return;
      try {
        final items = await (movie.isShow
                ? _service.showFriends(id, movie.id)
                : _service.friends(id, movie.id))
            .timeout(const Duration(seconds: 15));
        if (!_current(generation, id)) return;
        _loadedFriendIds.add(movie.homeKey);
        state.update(
            data: List.unmodifiable(items), loading: false, clearError: true);
        return;
      } catch (error) {
        if (!_current(generation, id)) return;
        final denied =
            error is ApiException && [401, 403].contains(error.statusCode);
        if (denied || attempt == 1) {
          state.update(
              data: denied ? const [] : null,
              loading: false,
              error: 'Friend activity unavailable');
          return;
        }
      }
    }
  }

  /// Explicit regeneration cannot be overwritten by an earlier section load.
  Future<bool> refreshRecommendations() async {
    if (_disposed || recommendations.value.loading || _userId == null) {
      return false;
    }
    final id = _userId!;
    final generation = _generation;
    final request = ++_recommendationsGeneration;
    bool current() =>
        _current(generation, id) && request == _recommendationsGeneration;
    recommendations.update(loading: true, clearError: true);
    try {
      final items = await _service.recommendations(id, refresh: true);
      if (!current()) {
        return false;
      }
      recommendations.update(
          data: List.unmodifiable(items.take(20)),
          loading: false,
          clearError: true);
      return true;
    } catch (error) {
      if (!current()) {
        return false;
      }
      recommendations.update(
          loading: false, error: 'Couldn’t refresh your picks.');
      rethrow;
    }
  }

  void removeRecommendation(int mediaKey) {
    if (_disposed) {
      return;
    }
    recommendations.update(
        data: List.unmodifiable(recommendations.value.data
            .where((movie) => movie.homeKey != mediaKey)));
  }

  void restoreRecommendation(MovieShort movie, int index) {
    if (_disposed ||
        recommendations.value.data
            .any((item) => item.homeKey == movie.homeKey)) {
      return;
    }
    final items = [...recommendations.value.data];
    items.insert(index.clamp(0, items.length), movie);
    recommendations.update(data: List.unmodifiable(items));
  }

  void removeContinueWatching(int showId) {
    if (_disposed) {
      return;
    }
    _continueGeneration++;
    _pendingContinueRemovals.add(showId);
    continueWatching.update(
        loading: false,
        data: List.unmodifiable(continueWatching.value.data
            .where((show) => show.showId != showId)));
    _persistContinueWatching();
  }

  void confirmContinueWatchingRemoval(int showId) {
    if (_disposed) return;
    _continueGeneration++;
    _pendingContinueRemovals.remove(showId);
    continueWatching.update(loading: false);
    _persistContinueWatching();
  }

  void _persistContinueWatching() {
    final owner = _userId, revision = _continueGeneration;
    if (owner == null) return;
    unawaited(_continueStore.write(owner, continueWatching.value.data,
        isCurrent: () =>
            !_disposed &&
            _userId == owner &&
            _auth.dbUser?.id == owner &&
            revision == _continueGeneration));
  }

  void restoreContinueWatching(ContinueWatchingShow show, int index) {
    if (_disposed ||
        continueWatching.value.data.any((item) => item.showId == show.showId)) {
      return;
    }
    final items = [...continueWatching.value.data];
    _continueGeneration++;
    _pendingContinueRemovals.remove(show.showId);
    items.insert(index.clamp(0, items.length), show);
    continueWatching.update(data: List.unmodifiable(items));
    _persistContinueWatching();
  }

  Future<bool> savedMovie(int id) async {
    final state = watchlist.value;
    if (_watchlistLoadStarted && !state.loading && state.error == null) {
      return state.data.ids.contains(id);
    }
    final user = _auth.dbUser!;
    if (user.movieWatchlist != null) {
      return user.movieWatchlist!
          .any((row) => row.movieId == id && row.removed != true);
    }
    return (await _service.watchlist(user.id)).contains(id);
  }

  void setWatchlistMembership(int movieId, bool saved, {bool? pending}) {
    if (_disposed) {
      return;
    }
    final previous = watchlist.value.data;
    final ids = {...previous.ids}, updates = {...previous.pending};
    saved ? ids.add(movieId) : ids.remove(movieId);
    if (pending != null) {
      pending ? updates.add(movieId) : updates.remove(movieId);
    }
    watchlist.update(data: HomeWatchlistState(ids: ids, pending: updates));
  }

  void finishWatchlistUpdate(int movieId) {
    if (_disposed) {
      return;
    }
    final previous = watchlist.value.data;
    watchlist.update(
        data: HomeWatchlistState(
            ids: previous.ids,
            pending: {...previous.pending}..remove(movieId)));
  }

  void dispose() {
    if (_disposed) {
      return;
    }
    if (_userId != null &&
        _auth.dbUser?.id == _userId &&
        !trending.value.loading &&
        trending.value.error == null) {
      _sessionSnapshot = _HomeSnapshot(
          _userId!,
          _trendingScope,
          trending.value.data,
          recommendations.value.data
              .map((movie) => movie.friendEndorsements.isEmpty
                  ? movie
                  : MovieShort.fromJson({
                      ...movie.toJson(),
                      'friendEndorsements': <dynamic>[],
                      'socialBoost': 0,
                    }))
              .toList(),
          continueWatching.value.data,
          friendInteractions,
          watchlist.value.data.ids,
          watchPlans.plans,
          watchPlans.requestsNeedingResponse,
          watchPlans.hasUsedPlans,
          _lastActivityVersion,
          _trendingIncomplete ||
              recommendations.value.data
                  .any((m) => m.friendEndorsements.isNotEmpty) ||
              recommendations.value.loading ||
              continueWatching.value.loading ||
              latestDiary.value.loading ||
              latestDiary.value.error != null ||
              watchlist.value.loading ||
              watchlist.value.data.pending.isNotEmpty,
          secondaryError.value,
          latestDiary.value.data,
          _appliedTasteRevision);
    }
    _disposed = true;
    EndorsementChanges.instance.removeListener(_friendshipChanged);
    TasteInterestChanges.instance.removeListener(_tasteChanged);
    _generation++;
    _auth.removeListener(_onAuthChanged);
    trending.dispose();
    recommendations.dispose();
    continueWatching.dispose();
    latestDiary.dispose();
    watchlist.dispose();
    secondaryError.dispose();
    for (final section in _friends.values) {
      section.dispose();
    }
    watchPlans.dispose();
  }
}

class _HomeSnapshot {
  const _HomeSnapshot(
      this.userId,
      this.trendingScope,
      this.trending,
      this.recommendations,
      this.continueWatching,
      this.friends,
      this.watchlist,
      this.plans,
      this.responseCount,
      this.hasUsedPlans,
      this.activityVersion,
      this.incomplete,
      this.secondaryError,
      this.latestDiary,
      this.tasteRevision);
  final String userId, trendingScope;
  final List<MovieShort> trending, recommendations;
  final List<ContinueWatchingShow> continueWatching;
  final Map<int, List<FriendMediaInteraction>> friends;
  final Set<int> watchlist;
  final List<WatchRequest> plans;
  final int responseCount;
  final bool hasUsedPlans;
  final int activityVersion, tasteRevision;
  final bool incomplete;
  final String? secondaryError;
  final MovieWatchEntry? latestDiary;
}
