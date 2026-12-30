import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/features/watchlist/domain/release_status.dart';
import 'package:flixie_app/features/watchlist/domain/tonight_filters.dart';
import 'package:flixie_app/models/friend_recommendation.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flixie_app/models/user.dart';

import '../../data/watchlist_data_service.dart';
import '../../data/watchlist_batches.dart';
import '../../models/watchlist_filters.dart';
import '../../models/watchlist_show_entry.dart';
import '../../models/watchlist_snapshot.dart';
import '../watchlist_selection.dart';

enum _Lookup { providers, friends }

typedef _Job = (String, _Lookup);

/// Owns Watchlist data, filtering and bounded visible-card enrichment.
/// The screen owns navigation, sheets and Flutter text/scroll controllers.
class WatchlistController extends ChangeNotifier {
  WatchlistController({
    required AuthProvider auth,
    WatchlistDataService? service,
    required void Function(VoidCallback) scheduleAfterFrame,
  })  : _auth = auth,
        _service = service ?? const WatchlistDataService(),
        _scheduleAfterFrame = scheduleAfterFrame;

  AuthProvider _auth;
  final WatchlistDataService _service;
  final void Function(VoidCallback) _scheduleAfterFrame;
  WatchlistSnapshot? _savedTitles;
  String? _savedTitlesOwner;
  int _savedTitlesGeneration = 0;
  Future<void>? _savedTitlesInFlight;
  (int, int, int)? _savedTitlesActivity;

  (int, int, int) get _savedActivity => (
        _auth.revisionFor(ActivityArea.watchlist),
        _auth.revisionFor(ActivityArea.diary),
        _auth.revisionFor(ActivityArea.showProgress),
      );

  /// Feature-local watched flags never stand in for AuthProvider's full diary.
  User? get user {
    final account = _auth.dbUser;
    return account == null || _savedTitlesOwner != account.id
        ? account
        : _savedTitles?.forSelection(account) ?? account;
  }

  bool _hasSavedTitles(User? account) =>
      account?.movieWatchlist != null &&
      account?.showWatchlist != null &&
      account?.watchedMovies != null &&
      account?.watchedShows != null;

  Future<void> _readSavedTitles({bool force = false}) {
    if (!force && _savedTitlesInFlight != null) return _savedTitlesInFlight!;
    final owner = _auth.dbUser?.id;
    if (owner == null || _disposed) return Future.value();
    final generation = ++_savedTitlesGeneration;
    final activity = _savedActivity;
    _savedTitlesActivity = activity;
    final authSnapshot = _listSnapshot(_auth);
    _savedTitlesOwner = owner;
    bool current() =>
        !_disposed &&
        generation == _savedTitlesGeneration &&
        _auth.dbUser?.id == owner &&
        activity == _savedActivity &&
        authSnapshot == _listSnapshot(_auth);
    final future = () async {
      var active = true;
      try {
        final snapshot = await _service
            .getSavedTitles(owner, current: () => active && current())
            .timeout(const Duration(seconds: 20));
        if (!current()) return;
        _savedTitles = snapshot;
        _savedTitlesActivity = activity;
        loadWatchlist();
      } catch (_) {
        if (!current()) return;
        _change(() {
          _loading = false;
          _loadError = 'Couldn’t load your watchlist';
        });
      } finally {
        // A timed-out HTTP response must not start another page.
        active = false;
      }
    }();
    _savedTitlesInFlight = future;
    future.whenComplete(() {
      if (identical(_savedTitlesInFlight, future)) _savedTitlesInFlight = null;
    });
    return future;
  }

  WatchlistFilters _filters = WatchlistFilters();
  WatchlistFilters get filters => WatchlistFilters.copy(_filters);
  String _searchQuery = '';
  String get searchQuery => _searchQuery;
  bool _disposed = false;
  int _changeDepth = 0;
  WatchlistSelection? _selectionCache;
  String? _availabilityDate, _availabilityOwner;
  String? get availabilityDate => _availabilityDate;
  Set<int> _availableMovieIds = {};
  bool loadingAvailability = false;
  String? availabilityError;
  int _availabilityGeneration = 0;
  bool get newlyAvailableOnly => _filters.availableMovieIds != null;

  Future<void> setAvailabilityDate(String? date) async {
    _availabilityDate = date;
    _availabilityOwner = _auth.dbUser?.id;
    final generation = ++_availabilityGeneration;
    final owner = _availabilityOwner;
    final parsed = date == null ? null : DateTime.tryParse(date);
    final valid = date != null &&
        RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date) &&
        parsed != null &&
        parsed.toIso8601String().startsWith(date);
    _change(() {
      _availableMovieIds = {};
      _filters.availableMovieIds = date == null ? null : <int>{};
      loadingAvailability = valid && owner != null;
      availabilityError =
          date != null && !valid ? 'This availability date is invalid.' : null;
    });
    if (!valid || owner == null) return;
    try {
      final ids = await _service.getNewlyAvailableMovies(date);
      if (_disposed ||
          generation != _availabilityGeneration ||
          owner != _auth.dbUser?.id) {
        return;
      }
      _change(() {
        _availableMovieIds = ids;
        if (newlyAvailableOnly) _filters.availableMovieIds = Set.of(ids);
        loadingAvailability = false;
      });
    } catch (_) {
      if (_disposed ||
          generation != _availabilityGeneration ||
          owner != _auth.dbUser?.id) {
        return;
      }
      _change(() {
        loadingAvailability = false;
        availabilityError = 'Couldn’t load the newly available films.';
      });
    }
  }

  void setNewlyAvailableOnly(bool enabled) => updateFilters((filters) {
        filters.availableMovieIds = enabled ? Set.of(_availableMovieIds) : null;
      });

  void _change(VoidCallback action) {
    if (_disposed) return;
    _selectionCache = null;
    _changeDepth++;
    try {
      action();
    } finally {
      _changeDepth--;
      if (_changeDepth == 0) notifyListeners();
    }
  }

  void updateFilters(void Function(WatchlistFilters) update) {
    final updated = WatchlistFilters.copy(_filters);
    update(updated);
    _filters = WatchlistFilters.copy(updated);
    filterWatchlist();
  }

  void setSearchQuery(String value) {
    _searchQuery = value;
    filterWatchlist();
  }

  @override
  void dispose() {
    _disposed = true;
    _savedTitlesGeneration++;
    _experienceGeneration++;
    _showDetailsRequest++;
    resetEnrichment();
    super.dispose();
  }

  void bindAuth(AuthProvider auth) {
    _savedTitlesGeneration++;
    _savedTitlesInFlight = null;
    _savedTitles = null;
    _allWatchlist = [];
    _allShowWatchlist = [];
    _auth = auth;
    _enrichmentOwner = null;
    _recommendationSnapshot = null;
    _experienceRequestKey = null;
    loadWatchlist();
  }

  void retryExperience() {
    _experienceRequestKey = null;
    filterWatchlist();
  }

  void setProviders(
      List<WatchProvider> catalog, Set<int> ids, bool enabled, bool rentals) {
    _searchProviders = List.of(catalog);
    updateFilters((filters) {
      filters.providerIds = {...ids};
      filters.servicesOnly = enabled;
      filters.includeRentals = rentals;
      if (filters.tab == 1) filters.tab = 0;
    });
  }

  void addMovie(WatchlistMovie item) {
    _allWatchlist.removeWhere((entry) => entry.movieId == item.movieId);
    _allWatchlist.add(item);
    _syncMembership();
    filterWatchlist();
    retryEnrichment(item);
  }

  void removeMovies(Set<int> ids) {
    _allWatchlist.removeWhere((item) => ids.contains(item.movieId));
    _syncMembership();
    filterWatchlist();
  }

  void removeShow(int id) {
    _allShowWatchlist =
        _allShowWatchlist.where((item) => item.showId != id).toList();
    _syncMembership();
    filterWatchlist();
  }

  List<WatchlistShowEntry> get allShowWatchlist =>
      UnmodifiableListView(_allShowWatchlist);
  List<WatchlistMovie> get allWatchlist => UnmodifiableListView(_allWatchlist);
  Set<String> get completedEnrichment =>
      UnmodifiableSetView(_completedEnrichment);
  String? get experienceError => _experienceError;
  Map<String, ExperienceFit> get experienceFits =>
      UnmodifiableMapView(_experienceFits);
  bool get experienceLoading => _experienceLoading;
  String? get experienceMessage => _experienceMessage;
  String? get experienceRequestKey => _experienceRequestKey;
  Map<int, List<FriendRecommendationItem>> get friendsByShowId =>
      UnmodifiableMapView(_friendsByShowId);
  bool get hasUncheckedExclusions => _hasUncheckedExclusions;
  String? get loadError => _loadError;
  bool get loading => _loading;
  bool get hasSavedTitles =>
      _hasSavedTitles(_auth.dbUser) || _savedTitles != null;
  bool get loadingFriends => _loadingFriends;
  bool get loadingShowWatchProviderAvailability =>
      _loadingShowWatchProviderAvailability;
  bool get loadingWatchProviderAvailability =>
      _loadingWatchProviderAvailability;
  Map<int, List<WatchProvider>> get movieWatchProviders =>
      UnmodifiableMapView(_movieWatchProviders);
  Map<int, List<FriendRecommendationItem>> get recommendationsByMovieId =>
      UnmodifiableMapView(_recommendationsByMovieId);
  List<WatchProvider> get savedProviders =>
      UnmodifiableListView(_savedProviders);
  List<WatchProvider> get searchProviders =>
      UnmodifiableListView(_searchProviders);
  Map<int, List<WatchProvider>> get showWatchProviders =>
      UnmodifiableMapView(_showWatchProviders);
  Set<int> get userWatchProviderIds =>
      UnmodifiableSetView(_userWatchProviderIds);
  Set<String> get userWatchProviderMatchKeys =>
      UnmodifiableSetView(_userWatchProviderMatchKeys);

  List<WatchlistMovie> _allWatchlist = [];
  List<WatchlistShowEntry> _allShowWatchlist = [];
  bool _loading = true;
  Set<int> _movieIds = UnmodifiableSetView(<int>{});
  Set<int> get movieIds => _movieIds;
  Set<int> _showIds = const {};
  bool isSaved(bool show, int id) => (show ? _showIds : _movieIds).contains(id);
  int _membershipRevision = 0;

  void _syncMembership() {
    final movies = _allWatchlist.map((e) => e.movieId).toSet();
    final shows = _allShowWatchlist.map((e) => e.showId).toSet();
    if (setEquals(_movieIds, movies) && setEquals(_showIds, shows)) return;
    _membershipRevision++;
    _movieIds = UnmodifiableSetView(movies);
    _showIds = shows;
    _movieWatchProviders.removeWhere((id, _) => !movies.contains(id));
    _showWatchProviders.removeWhere((id, _) => !shows.contains(id));
    _canWatchNowByMovieId.removeWhere((id, _) => !movies.contains(id));
    _recommendationsByMovieId.removeWhere((id, _) => !movies.contains(id));
    _friendsByShowId.removeWhere((id, _) => !shows.contains(id));
  }

  String? _loadError;

  String? _experienceMessage;
  bool _hasUncheckedExclusions = false;
  bool _experienceLoading = false;
  String? _experienceError, _experienceRequestKey;
  int _experienceGeneration = 0;
  Record? _experienceCriteria;
  int? _experienceMembership;
  final Map<String, ExperienceFit> _experienceFits = {};
  bool get usesExperience =>
      _filters.findingToday ||
      _filters.mood != WatchlistMood.any ||
      _filters.avoid.isNotEmpty ||
      _filters.request.isNotEmpty;
  String experienceKey(Object item) => item is WatchlistMovie
      ? 'movie:${item.movieId}'
      : 'show:${(item as WatchlistShowEntry).showId}';
  bool _fitsExperience(String key) =>
      !usesExperience || (_experienceFits[key]?.eligible ?? false);

  Future<void> _loadExperience(String requestKey) async {
    if (_disposed || !usesExperience || requestKey != _experienceRequestKey) {
      return;
    }
    final generation = _experienceGeneration;
    bool current() =>
        !_disposed &&
        generation == _experienceGeneration &&
        _experienceRequestKey == requestKey;
    _change(() {
      _experienceLoading = true;
      _experienceError = null;
    });
    final titles = <Map<String, dynamic>>[
      for (final id in _movieIds)
        if (!_experienceFits.containsKey('movie:$id'))
          {'id': id, 'mediaType': 'movie'},
      for (final id in _showIds)
        if (!_experienceFits.containsKey('show:$id'))
          {'id': id, 'mediaType': 'show'},
    ];
    final preferences = {
      'mood': _filters.mood.id,
      'avoid': _filters.avoid.toList(),
      'request': _filters.request,
      'includePossible': true,
      'includeUnknownContent': false
    };
    try {
      // The first two requests also negotiate the limit, without a preflight.
      // Keep it local to this filter run and require both servers to agree.
      const expandedSize = 100;
      var size = watchlistBatchSize;
      var offset = 0;
      var legacyOnly = false;
      while (offset < titles.length && current()) {
        final end = min(offset + 2 * size, titles.length);
        final List<dynamic> results;
        try {
          results = await Future.wait([
            for (var start = offset; start < end; start += size)
              _service.getExperienceFits(body: {
                ...preferences,
                'titles': titles.sublist(start, min(start + size, end))
              }),
          ]);
        } on ApiException catch (error) {
          // A rolling deploy can send a larger read to an older server.
          if (error.statusCode != 400 || size == watchlistBatchSize) rethrow;
          size = watchlistBatchSize;
          legacyOnly = true;
          continue;
        }
        if (!current()) return;
        offset = end;
        size = !legacyOnly &&
                results.every((data) => data['maxTitles'] == expandedSize)
            ? expandedSize
            : watchlistBatchSize;
        for (final data in results) {
          _experienceMessage = data['message'] as String?;
          for (final row in data['results'] as List) {
            _experienceFits['${row['mediaType']}:${row['id']}'] =
                ExperienceFit.fromJson(Map<String, dynamic>.from(row));
          }
        }
      }
    } catch (_) {
      if (!current()) return;
      _experienceError =
          'Couldn’t find your picks right now. Your choices are saved.';
    }
    if (!current()) return;
    _change(() {
      _hasUncheckedExclusions =
          _experienceFits.values.any((fit) => fit.hasUncheckedExclusions);
      _experienceLoading = false;
    });
  }

  List<WatchProvider> _savedProviders = [];
  List<WatchProvider> _searchProviders = [];

  bool Function(List<WatchProvider>) _serviceMatcher(WatchlistFilters filters) {
    if (!filters.servicesOnly) return (_) => true;
    final ids = filters.providerIds ?? _userWatchProviderIds;
    final names = [
      ..._savedProviders,
      ..._searchProviders,
      ...filters.serviceCatalog
    ]
        .where((provider) => ids.contains(provider.id))
        .map((provider) => provider.matchKey)
        .toSet();
    return (offers) => matchesWatchServices(offers,
        selectedIds: ids,
        selectedNames: names,
        includeRentals: filters.includeRentals);
  }

  // Active filters

  final Map<int, List<WatchProvider>> _movieWatchProviders = {};
  final Map<int, List<WatchProvider>> _showWatchProviders = {};
  final Map<int, bool> _canWatchNowByMovieId = {};
  Set<int> _userWatchProviderIds = {};
  Set<String> _userWatchProviderMatchKeys = {};
  bool _loadingWatchProviderAvailability = false;
  bool _loadingShowWatchProviderAvailability = false;
  int _watchProviderAvailabilityRequest = 0;
  final Map<int, List<FriendRecommendationItem>> _recommendationsByMovieId = {};
  int _recommendationsRequest = 0;
  int _showDetailsRequest = 0;
  final Map<int, TvShow> _showDetails = {};
  bool _loadingFriends = false;
  final Map<int, List<FriendRecommendationItem>> _friendsByShowId = {};

  Record? _watchlistSnapshot;
  Record? _recommendationSnapshot;
  Set<int>? _subscriptionSnapshot;
  bool _refreshing = false;
  final Map<_Job, Object> _pendingEnrichment = {};
  final Set<_Job> _scheduled = {};
  final Set<_Job> _finished = {};
  final Set<_Job> _inFlight = {};
  final Set<String> _completedEnrichment = {};
  bool get hasPendingEnrichment => _scheduled.length > _finished.length;
  bool _enrichmentRunning = false;
  int _enrichmentGeneration = 0;
  Record? _enrichmentView;
  String? _enrichmentOwner;

  void resetEnrichment() {
    _enrichmentGeneration++;
    _enrichmentView = null;
    _pendingEnrichment.clear();
    _scheduled.clear();
    _finished.clear();
    _inFlight.clear();
    _completedEnrichment.clear();
    _loadingFriends = false;
    _loadingWatchProviderAvailability = false;
    _loadingShowWatchProviderAvailability = false;
    ++_recommendationsRequest;
    ++_watchProviderAvailabilityRequest;
  }

  // Cards need both lookups. A filter only needs its own lookup offscreen.
  void scheduleEnrichment(Iterable<Object> items,
      {bool providers = true, bool friends = true}) {
    final fresh = <_Job, Object>{};
    for (final item in items) {
      final key = experienceKey(item);
      if (providers && _scheduled.add((key, _Lookup.providers))) {
        final cached = item is WatchlistMovie
            ? _movieWatchProviders.containsKey(item.movieId)
            : _showWatchProviders
                .containsKey((item as WatchlistShowEntry).showId);
        if (cached && _savedProviderRead != null) {
          _finished.add((key, _Lookup.providers));
          if (_finished.contains((key, _Lookup.friends))) {
            _completedEnrichment.add(key);
          }
        } else {
          fresh[(key, _Lookup.providers)] = item;
        }
      }
      if (friends && _scheduled.add((key, _Lookup.friends))) {
        fresh[(key, _Lookup.friends)] = item;
      }
    }
    if (fresh.isEmpty) return;
    final generation = _enrichmentGeneration;
    final view = _enrichmentView;
    _scheduleAfterFrame(() {
      if (_disposed ||
          generation != _enrichmentGeneration ||
          view != _enrichmentView) {
        return;
      }
      final previous = Map.of(_pendingEnrichment);
      _pendingEnrichment
        ..clear()
        ..addAll(fresh)
        ..addAll(previous);
      unawaited(_drainEnrichment());
    });
  }

  Future<void> _drainEnrichment() async {
    if (_enrichmentRunning) return;
    _enrichmentRunning = true;
    try {
      while (!_disposed && _pendingEnrichment.isNotEmpty) {
        final generation = _enrichmentGeneration;
        final titles = <String>{};
        final providers = <Object>[], friends = <Object>[];
        // Keep the initial card page small. Full service filters can use the
        // complete provider batch without fetching friends for hidden titles.
        final limit = (_filters.servicesOnly || _filters.tab == 1) &&
                !_filters.friendsOnly
            ? watchlistBatchSize
            : 20;
        for (final entry in _pendingEnrichment.entries) {
          final (key, lookup) = entry.key;
          if (titles.length >= limit && !titles.contains(key)) break;
          titles.add(key);
          _inFlight.add(entry.key);
          (lookup == _Lookup.providers ? providers : friends).add(entry.value);
        }
        for (final job in _inFlight) {
          _pendingEnrichment.remove(job);
        }
        await Future.wait([
          if (providers.isNotEmpty) _loadWatchProviderAvailability(providers),
          if (friends.isNotEmpty)
            _loadFriendRecommendations(
                friends.whereType<WatchlistMovie>().toList(),
                shows: friends.whereType<WatchlistShowEntry>().toList()),
        ]);
        if (_disposed || generation != _enrichmentGeneration) continue;
        _change(() {
          _finished.addAll(_inFlight);
          _inFlight.clear();
          for (final key in titles) {
            if (_finished.contains((key, _Lookup.friends)) &&
                _finished.contains((key, _Lookup.providers))) {
              _completedEnrichment.add(key);
            }
          }
        });
      }
    } finally {
      _enrichmentRunning = false;
    }
  }

  void retryEnrichment(Object item) {
    final key = experienceKey(item);
    for (final lookup in _Lookup.values) {
      final job = (key, lookup);
      if (_inFlight.contains(job)) continue;
      _scheduled.remove(job);
      _finished.remove(job);
    }
    _completedEnrichment.remove(key);
    scheduleEnrichment([item]);
    _change(() {});
  }

  void onUserChanged() {
    if (_disposed) return;
    final auth = _auth;
    if (_savedTitlesOwner != auth.dbUser?.id) {
      _filters = WatchlistFilters();
      _searchQuery = '';
      _savedTitlesGeneration++;
      _savedTitlesInFlight = null;
      _savedTitles = null;
      _savedTitlesActivity = null;
      _savedTitlesOwner = auth.dbUser?.id;
      _allWatchlist = [];
      _allShowWatchlist = [];
      loadWatchlist();
      return;
    }
    if (_refreshing) return;
    final ids = auth.cachedUserWatchProviderIds;
    if (!setEquals(ids, _subscriptionSnapshot)) {
      final reloadNames =
          _savedProviderRead != null && ids != null && ids.isNotEmpty;
      _subscriptionSnapshot = ids?.toSet();
      _savedProviderRead = null;
      _userWatchProviderIds = {...?ids};
      _userWatchProviderMatchKeys = {};
      _savedProviders = [];
      _canWatchNowByMovieId.clear();
      final owner = auth.dbUser?.id;
      if (reloadNames && owner != null) {
        unawaited(_loadSavedProviders(owner).then((_) {
          if (!_disposed && _auth.dbUser?.id == owner) _change(() {});
        }));
      }
      filterWatchlist();
    }
    // Provider work is published by the requesting page on completion.
    // No library walk is needed for an unrelated account notification.
    if (_listSnapshot(auth) != _watchlistSnapshot) {
      if (_hasSavedTitles(auth.dbUser)) {
        _savedTitlesGeneration++;
        _savedTitlesInFlight = null;
        _savedTitles = null;
      } else {
        unawaited(_readSavedTitles(force: true));
      }
      loadWatchlist();
    } else if (_friendSnapshot(auth) != _recommendationSnapshot) {
      _recommendationSnapshot = _friendSnapshot(auth);
      _recommendationsByMovieId.clear();
      _friendsByShowId.clear();
      resetEnrichment();
      filterWatchlist();
    }
    if ((_savedTitles != null || _savedTitlesInFlight != null) &&
        _savedTitlesActivity != _savedActivity) {
      _savedTitlesActivity = _savedActivity;
      unawaited(_readSavedTitles(force: true));
    }
  }

  // AuthProvider replaces edited collections and retains the others on
  // profile copies. List identity gives a constant-time change check.
  Record _listSnapshot(AuthProvider auth) {
    final account = auth.dbUser;
    return (
      account?.id,
      account?.movieWatchlist,
      account?.showWatchlist,
      account?.watchedMovies,
      account?.watchedShows,
      account?.watchProviderRegion
    );
  }

  Record _friendSnapshot(AuthProvider auth) => (
        auth.dbUser?.id,
        auth.friendDataVersion,
        auth.revisionFor(ActivityArea.social),
        auth.revisionFor(ActivityArea.recommendations),
      );

  Future<void> refreshWatchlist() async {
    if (_refreshing) return;
    _refreshing = true;
    if (!hasSavedTitles) {
      _change(() {
        _loading = true;
        _loadError = null;
      });
    }
    try {
      _experienceRequestKey = null;
      _savedProviderRead = null;
      _service.invalidateSavedProviders();
      await _readSavedTitles(force: true);
    } catch (_) {
      if (!_disposed) {
        _change(() => _loadError = 'Couldn’t refresh your watchlist');
      }
    } finally {
      _refreshing = false;
      onUserChanged();
    }
  }

  void loadWatchlist() {
    final account = _auth.dbUser;
    final authProvider = _auth;
    final detailsRequest = ++_showDetailsRequest;
    resetEnrichment();
    final owner = '${account?.id}:${account?.watchProviderRegion}';
    if (_enrichmentOwner != owner) {
      _enrichmentOwner = owner;
      _experienceGeneration++;
      _experienceRequestKey = null;
      _experienceFits.clear();
      _filters.opportunityMovieIds = null;
      _subscriptionSnapshot = _auth.cachedUserWatchProviderIds?.toSet();
      _savedProviderRead = null;
      _movieWatchProviders.clear();
      _showWatchProviders.clear();
      _canWatchNowByMovieId.clear();
      _userWatchProviderIds = {...?_subscriptionSnapshot};
      _userWatchProviderMatchKeys = {};
      _savedProviders = [];
      _recommendationsByMovieId.clear();
      _friendsByShowId.clear();
      _syncMembership();
    }
    _savedTitlesOwner = account?.id;
    _watchlistSnapshot = _listSnapshot(authProvider);
    _loadError = null;
    if (account != null && !_hasSavedTitles(account) && _savedTitles == null) {
      _change(() => _loading = true);
      unawaited(_readSavedTitles());
      return;
    }
    if (_availabilityDate != null && _availabilityOwner != account?.id) {
      unawaited(setAvailabilityDate(_availabilityDate));
    }
    if (_refreshing) {
      _movieWatchProviders.clear();
      _showWatchProviders.clear();
      _canWatchNowByMovieId.clear();
    }
    if (_refreshing ||
        _recommendationSnapshot != _friendSnapshot(authProvider)) {
      _recommendationSnapshot = _friendSnapshot(authProvider);
      _recommendationsByMovieId.clear();
      _friendsByShowId.clear();
    }
    final selectionUser = user;
    final userWatchlist = selectionUser?.movieWatchlist;
    final userShowWatchlist = selectionUser?.showWatchlist;

    if (userWatchlist == null && userShowWatchlist == null) {
      ++_recommendationsRequest;
      _change(() {
        _allWatchlist = [];
        _allShowWatchlist = [];
        _syncMembership();
        _recommendationsByMovieId.clear();
        _friendsByShowId.clear();
        _movieWatchProviders.clear();
        _showWatchProviders.clear();
        ++_watchProviderAvailabilityRequest;
        filterWatchlist();
        _loading = false;
      });
      return;
    }

    try {
      // The list is already typed - just filter out removed entries
      final watchlist = (userWatchlist ?? const <WatchlistMovie>[])
          .where((item) => item.removed != true)
          .toList();
      for (final entry in (userShowWatchlist ?? const []).whereType<Map>()) {
        final id = int.tryParse('${entry['showId']}');
        final summary = id == null ? null : _service.cachedShow(id);
        if (summary != null) _showDetails[id!] = summary;
      }
      final showWatchlist = (userShowWatchlist ?? const [])
          .whereType<Map>()
          .map((item) => WatchlistShowEntry.fromJson(
                Map<String, dynamic>.from(item),
              ))
          .where((item) => !item.removed && item.showId > 0)
          .map((item) =>
              item.needsDetails && _showDetails.containsKey(item.showId)
                  ? item.withShow(_showDetails[item.showId]!)
                  : item)
          .toList(growable: false);

      _change(() {
        _allWatchlist = watchlist;
        _allShowWatchlist = showWatchlist;
        _syncMembership();
        filterWatchlist();
        _loading = false;
      });

      _loadMissingShowDetails(showWatchlist, detailsRequest);
    } catch (e) {
      debugPrint('Error loading watchlist: $e');
      _change(() {
        _loading = false;
        _loadError = 'Couldn’t load your watchlist';
      });
    }
  }

  Future<void> _loadFriendRecommendations(List<WatchlistMovie> watchlist,
      {List<WatchlistShowEntry>? shows}) async {
    final request = ++_recommendationsRequest;
    final snapshot = _friendSnapshot(_auth);
    if (snapshot != _recommendationSnapshot) {
      // Do not display a previous viewer's or former friend's recommendation.
      _recommendationsByMovieId.clear();
      _friendsByShowId.clear();
    }
    _recommendationSnapshot = snapshot;
    // A single edit should not repeat a friends filter across the library.
    final ids = watchlist
        .map((item) => item.movieId)
        .where((id) =>
            !_filters.friendsOnly || !_recommendationsByMovieId.containsKey(id))
        .toSet();
    final showIds = (shows ?? _allShowWatchlist)
        .map((item) => item.showId)
        .where(
            (id) => !_filters.friendsOnly || !_friendsByShowId.containsKey(id))
        .toSet();
    if (ids.isEmpty && showIds.isEmpty) return;
    _change(() => _loadingFriends = true);
    bool current() => !_disposed && request == _recommendationsRequest;
    Future<Map<int, FriendRecommendationResponse>> safe(
        Future<Map<int, FriendRecommendationResponse>> future) async {
      try {
        return await future;
      } catch (_) {
        return {};
      }
    }

    void publish(Map<int, FriendRecommendationResponse> results,
        Map<int, List<FriendRecommendationItem>> target) {
      if (!current()) return;
      _change(() {
        target.addEntries(
            results.entries.map((e) => MapEntry(e.key, e.value.friends)));
      });
    }

    await Future.wait([
      if (ids.isNotEmpty)
        safe(_service.getMovieFriends(ids,
            isCurrent: current,
            onProgress: (results) =>
                publish(results, _recommendationsByMovieId))),
      if (showIds.isNotEmpty)
        safe(_service.getShowFriends(showIds,
            isCurrent: current,
            onProgress: (results) => publish(results, _friendsByShowId))),
    ]);
    if (!current()) return;
    _change(() => _loadingFriends = false);
  }

  Future<List<WatchProvider>>? _savedProviderRead;

  // Movies and shows share one catalogue, including concurrent first pages.
  // Preserve name matching when an offer uses a replacement provider ID.
  Future<void> _loadSavedProviders(String owner) async {
    final read = _savedProviderRead ??= _service.getSavedProviders(owner);
    try {
      final saved = await read;
      if (_disposed ||
          !identical(read, _savedProviderRead) ||
          owner != _auth.dbUser?.id) {
        return;
      }
      _userWatchProviderIds = {...?_auth.cachedUserWatchProviderIds};
      _savedProviders = saved;
      _userWatchProviderMatchKeys = saved
          .where((provider) => _userWatchProviderIds.contains(provider.id))
          .map((provider) => provider.matchKey)
          .toSet();
    } catch (_) {
      if (identical(read, _savedProviderRead)) _savedProviderRead = null;
    }
  }

  Future<void> _loadWatchProviderAvailability(List<Object> titles) async {
    final request = ++_watchProviderAvailabilityRequest;
    final auth = _auth;
    final account = auth.dbUser;
    if (account == null) return;
    bool current() =>
        !_disposed &&
        request == _watchProviderAvailabilityRequest &&
        auth.dbUser?.id == account.id &&
        auth.dbUser?.watchProviderRegion == account.watchProviderRegion;
    final movies = titles
        .whereType<WatchlistMovie>()
        .map((item) => item.movieId)
        .where((id) => !_movieWatchProviders.containsKey(id))
        .toSet();
    final shows = titles
        .whereType<WatchlistShowEntry>()
        .map((item) => item.showId)
        .where((id) => !_showWatchProviders.containsKey(id))
        .toSet();
    if (movies.isEmpty && shows.isEmpty && _savedProviderRead != null) return;

    void readCache() {
      final movieOffers = auth.cachedWatchProvidersByMovieId;
      for (final id in movies) {
        final offers = movieOffers[id];
        if (offers == null || !_movieIds.contains(id)) continue;
        _movieWatchProviders[id] = offers;
        _canWatchNowByMovieId[id] = offers.any((provider) =>
            provider.isIncludedOffer && _isUserProvider(provider));
      }
      if (shows.isEmpty) return;
      final showOffers = auth.cachedWatchProvidersByShowId;
      for (final id in shows) {
        final offers = showOffers[id];
        if (offers != null && _showIds.contains(id)) {
          _showWatchProviders[id] = offers;
        }
      }
    }

    _change(() {
      readCache();
      _loadingWatchProviderAvailability = movies.isNotEmpty &&
          (movies.any((id) => !_movieWatchProviders.containsKey(id)) ||
              auth.cachedUserWatchProviderIds == null);
      _loadingShowWatchProviderAvailability = shows.isNotEmpty;
    });
    try {
      await auth.ensureWatchProviderCache(movieIds: movies, showIds: shows);
      if (!current()) return;
      await _loadSavedProviders(account.id);
    } catch (error) {
      apiLogger.w('Watchlist availability unavailable: $error');
    } finally {
      if (current()) {
        _change(() {
          readCache();
          _loadingWatchProviderAvailability = false;
          _loadingShowWatchProviderAvailability = false;
        });
      }
    }
  }

  Future<void> _loadMissingShowDetails(
      List<WatchlistShowEntry> entries, int request) async {
    final ids = entries
        .where((entry) =>
            entry.needsDetails && !_showDetails.containsKey(entry.showId))
        .map((entry) => entry.showId)
        .toSet()
        .toList();
    for (var start = 0; start < ids.length; start += 25) {
      if (_disposed || request != _showDetailsRequest) return;
      final chunk = ids.skip(start).take(25).toList();
      var shows = <TvShow>[];
      try {
        shows = await _service.getShows(chunk);
      } catch (error) {
        apiLogger.w('Show detail batch unavailable: $error');
      }
      // Recover omitted entries and older servers without the batch endpoint.
      final received = shows.map((show) => show.id).toSet();
      final missing = chunk.where((id) => !received.contains(id)).toList();
      for (var offset = 0; offset < missing.length; offset += 5) {
        if (_disposed || request != _showDetailsRequest) return;
        final recovered =
            await Future.wait(missing.skip(offset).take(5).map((id) async {
          try {
            return await _service.getShow(id);
          } catch (error) {
            apiLogger.w('Could not load watchlist show $id: $error');
            return null;
          }
        }));
        shows.addAll(recovered.whereType<TvShow>());
      }
      if (_disposed || request != _showDetailsRequest) return;
      _change(() {
        for (final show in shows) {
          if (chunk.contains(show.id) && show.name != 'Unknown Show') {
            _showDetails[show.id] = show;
          }
        }
        _allShowWatchlist = _allShowWatchlist
            .map((entry) =>
                entry.needsDetails && _showDetails.containsKey(entry.showId)
                    ? entry.withShow(_showDetails[entry.showId]!)
                    : entry)
            .toList();
        filterWatchlist();
      });
    }
  }

  bool isAvailableOnUserProviders(int movieId) {
    final cached = _canWatchNowByMovieId[movieId];
    if (cached != null) return cached;

    final providers = _movieWatchProviders[movieId] ?? const <WatchProvider>[];
    return providers.any(
        (provider) => provider.isIncludedOffer && _isUserProvider(provider));
  }

  void filterWatchlist() {
    if (!usesExperience && _experienceRequestKey != null) {
      _experienceGeneration++;
      _experienceRequestKey = null;
      _experienceLoading = false;
      _experienceError = null;
      _experienceFits.clear();
    }
    if (usesExperience) {
      final criteria = (
        _auth.dbUser?.id,
        _filters.mood,
        (_filters.avoid.toList()..sort()).join(','),
        _filters.request
      );
      final reset =
          _experienceRequestKey == null || _experienceCriteria != criteria;
      if (reset || _experienceMembership != _membershipRevision) {
        if (reset) {
          _experienceFits.clear();
          _experienceMessage = null;
          _hasUncheckedExclusions = false;
        } else {
          final keys = {
            for (final id in _movieIds) 'movie:$id',
            for (final id in _showIds) 'show:$id'
          };
          _experienceFits.removeWhere((key, _) => !keys.contains(key));
        }
        _experienceMembership = _membershipRevision;
        _experienceCriteria = criteria;
        final key = (++_experienceGeneration).toString();
        _experienceRequestKey = key;
        Future.microtask(() => _loadExperience(key));
      }
    }
    _change(() {});
  }

  List<String> allGenres() => _selection.allGenres();
  List<int> allYears() => _selection.allYears();

  bool get hasActiveFilters =>
      _filters.recommendations != null ||
      _filters.opportunityMovieIds != null ||
      newlyAvailableOnly ||
      usesExperience ||
      _filters.servicesOnly ||
      _filters.release != null ||
      _filters.genre != null ||
      _filters.minRating != null ||
      _filters.year != null ||
      _filters.maxRuntime != null;

  bool _isUserProvider(WatchProvider provider) =>
      _userWatchProviderIds.contains(provider.id) ||
      _userWatchProviderMatchKeys.contains(provider.matchKey);
  void clearFilters() {
    _searchQuery = '';
    _change(() {
      _filters.sort = 'recent';
      _filters.opportunity = null;
      _filters.serviceCatalog = const [];
      _filters.friendsOnly = false;
      _filters.recommendations = null;
      _filters.availableMovieIds = null;
      _filters.opportunityMovieIds = null;
      _filters.tab = 0;
      _filters.media = 0;
      _filters.release = null;
      _filters.genre = null;
      _filters.minRating = null;
      _filters.year = null;
      _filters.maxRuntime = null;
      _filters.mood = WatchlistMood.any;
      _filters.avoid = {};
      _filters.request = '';
      _filters.findingToday = false;
      _experienceMessage = null;
      _hasUncheckedExclusions = false;
      _experienceGeneration++;
      _experienceRequestKey = null;
      _experienceLoading = false;
      _experienceError = null;
      _experienceFits.clear();
      _filters.servicesOnly = false;
      _filters.includeRentals = false;
      _filters.providerIds = null;
      _searchProviders = [];
    });
    filterWatchlist();
  }

  bool get comingSoonOnly =>
      _filters.release == ReleaseStatus.comingSoon || _filters.tab == 2;

  String sortByLabel() {
    if (comingSoonOnly) return 'Soonest first';
    switch (_filters.sort) {
      case 'runtimeAsc':
        return 'Shortest first';
      case 'recent':
        return 'Date added';
      case 'titleAsc':
        return 'Title A–Z';
      case 'titleDesc':
        return 'Title Z–A';
      case 'ratingDesc':
        return 'Rating';
      case 'yearDesc':
        return 'Year (Newest)';
      case 'yearAsc':
        return 'Year (Oldest)';
      default:
        return 'Date added';
    }
  }

  WatchlistSelection get _selection => _selectionCache ??= _select(_filters);

  int previewFilterCount(WatchlistFilters draft) {
    final preview = WatchlistFilters.copy(_filters)..applySortAndFilter(draft);
    if (preview.opportunity != null || _filters.opportunity != null) {
      preview.opportunityMovieIds = draft.opportunityMovieIds;
    }
    final projection = _select(preview);
    if (preview.servicesOnly || preview.friendsOnly) {
      scheduleEnrichment(projection.enrichmentCandidates,
          providers: preview.servicesOnly, friends: preview.friendsOnly);
    }
    return projection.visibleCount;
  }

  WatchlistSelection _select(WatchlistFilters filters) => WatchlistSelection(
        filters: filters,
        searchQuery: searchQuery,
        movies: _allWatchlist,
        shows: _allShowWatchlist,
        user: _auth.dbUser,
        savedWatchedMovieIds: _savedTitlesOwner == _auth.dbUser?.id
            ? _savedTitles?.watchedMovieIds
            : null,
        movieFriends: _recommendationsByMovieId,
        showFriends: _friendsByShowId,
        movieProviders: _movieWatchProviders,
        showProviders: _showWatchProviders,
        experienceFits: _experienceFits,
        usesExperience: usesExperience,
        fitsExperience: _fitsExperience,
        matchesServices: _serviceMatcher(filters),
        canWatchMovie: isAvailableOnUserProviders,
        isUserProvider: _isUserProvider,
      );

  List<Object> get visibleItems => _selection.visibleItems;

  bool isMovieWatched(int id) => _selection.isMovieWatched(id);

  bool get missingFriendResults =>
      _selection.enrichmentCandidates.any((item) => item is WatchlistMovie
          ? !_recommendationsByMovieId.containsKey(item.movieId)
          : !_friendsByShowId.containsKey((item as WatchlistShowEntry).showId));

  bool get missingProviderResults =>
      _selection.enrichmentCandidates.any((item) => item is WatchlistMovie
          ? !_movieWatchProviders.containsKey(item.movieId)
          : !_showWatchProviders
              .containsKey((item as WatchlistShowEntry).showId));

  void prepareEnrichment(List<Object> items) {
    final view = (
      _membershipRevision,
      _allWatchlist,
      _allShowWatchlist,
      _filters.availableMovieIds,
      _filters.opportunityMovieIds,
      _filters.media,
      _filters.tab,
      _filters.friendsOnly,
      _filters.recommendations,
      _filters.servicesOnly,
      searchQuery,
      _filters.sort,
      _filters.genre,
      _filters.minRating,
      _filters.year,
      _filters.maxRuntime,
      _filters.release,
      _filters.mood,
      _filters.request,
    );
    if (_enrichmentView != view) {
      _enrichmentView = view;
      _pendingEnrichment.clear();
      _scheduled.retainWhere(
          (job) => _finished.contains(job) || _inFlight.contains(job));
      final providers = _filters.tab == 1 || _filters.servicesOnly;
      if (_filters.friendsOnly || providers) {
        scheduleEnrichment(_selection.enrichmentCandidates,
            providers: providers, friends: _filters.friendsOnly);
      }
    }
    scheduleEnrichment(items.take(20));
  }
}
