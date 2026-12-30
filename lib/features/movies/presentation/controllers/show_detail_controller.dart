import '../../../watchlist/data/guest_watchlist_store.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/models/movie_list.dart';
import 'package:flixie_app/features/movies/data/media_review_service.dart';
import 'package:flixie_app/models/review.dart';
import 'package:flixie_app/models/watch_provider.dart';
import '../../data/show_detail_service.dart';
import '../../models/episode_catch_up.dart';
import '../../models/title_video.dart';

enum ShowDetailAction { watchlist, favorite }

/// TV data loading, section retry and viewer-scoped progress/action state.
class ShowDetailController extends ChangeNotifier {
  ShowDetailController(
      {required this.auth, this.service = const ShowDetailService()}) {
    _viewer = auth.dbUser?.id;
    auth.addListener(_onAuthChanged);
  }
  final AuthProvider auth;
  final ShowDetailService service;
  String? _rawId, _viewer;
  int _generation = 0, _listsGeneration = 0;
  bool _disposed = false;
  int get generation => _generation;
  bool get isDisposed => _disposed;
  int? get showId => int.tryParse(_rawId ?? '');
  final _retries = <String, Future<void> Function()>{};
  final _sectionVersions = <String, int>{};
  TvShow? show;
  List<TitleVideo> extras = const [];
  Future<void>? _extrasRequest;

  Future<void> ensureOverview() {
    final id = showId;
    if (_disposed ||
        id == null ||
        show?.id != id ||
        auth.dbUser?.id != _viewer) {
      return Future.value();
    }
    return _extrasRequest ??= _loadExtras(id, _generation, _viewer);
  }

  Future<void> _loadExtras(int id, int generation, String? viewer) async {
    try {
      final videos =
          await service.extras(id, auth.dbUser?.watchProviderRegion ?? 'GB');
      if (owns(generation, viewer)) change(() => extras = videos);
    } catch (_) {
      if (owns(generation, viewer)) change(() => extras = const []);
    }
  }

  List<WatchProvider> watchProviders = [];
  List<TvShowCredit> cast = [];
  bool hasMoreCast = false;
  List<TvShowCredit> crew = [];
  TitleReviewPage reviewPage = const TitleReviewPage([]);
  int? get reviewCount => _viewer == null
      ? null
      : !reviewsLoading && !reviewsFailed
          ? reviewPage.total
          : friendSummary?.reviewCount;
  bool get needsReviewFallback =>
      _viewer != null &&
      !pendingDetails.contains('friend activity') &&
      reviewCount == null;
  bool reviewsLoading = true;
  bool reviewsFailed = false;
  Future<void> Function()? _loadReviews;
  bool _reviewsRequested = false;

  Future<void> ensureReviews() async {
    if (_disposed || auth.dbUser?.id != _viewer || _viewer == null) return;
    _reviewsRequested = true;
    final load = _loadReviews;
    _loadReviews = null;
    await load?.call();
  }

  TvShowFriendSummary? friendSummary;
  List<MovieList> myListsContainingShow = [];
  Set<int> userProviderIds = {};
  Set<String> userProviderMatchKeys = {};
  bool isLoading = true;
  String? error;
  bool inWatchlist = false;
  bool isFavorite = false;
  int? userRating;
  String? userRecommendation;
  bool isRatingLoading = false;
  bool? episodeReminderEnabled;
  bool savingEpisodeReminder = false;
  bool episodeReminderFailed = false;

  Future<void> toggleEpisodeReminder() async {
    final viewer = _viewer, id = showId, owner = _generation;
    final enabled = episodeReminderEnabled;
    if (viewer == null ||
        id == null ||
        !owns(owner, viewer) ||
        enabled == null ||
        savingEpisodeReminder ||
        detailsLoading) {
      return;
    }
    change(() {
      savingEpisodeReminder = true;
      episodeReminderFailed = false;
    });
    try {
      await service.setEpisodeReminder(viewer, id, !enabled);
      if (owns(owner, viewer)) episodeReminderEnabled = !enabled;
    } catch (_) {
      // Sign-out also invalidates an in-flight API request with a StateError.
      if (owns(owner, viewer)) episodeReminderFailed = true;
    } finally {
      if (owns(owner, viewer)) change(() => savingEpisodeReminder = false);
    }
  }

  bool listsContainingShowLoading = false;
  ShowDetailAction? updatingAction;
  int? selectedSeasonNumber;
  final failedSeasons = <int>{};
  final _seasonLoads = <int, Future<bool>>{};

  Future<bool> selectSeason(int number) {
    if (_disposed || updatingRange) return Future.value(false);
    change(() {
      clearTickUndo();
      selectedSeasonNumber = number;
    });
    return loadSeason(number);
  }

  // When the last episode is ticked, fetch only the next unfinished season
  // for the timeline. A failed season stays available for an explicit retry.
  void loadNextAfterProgress() {
    final next = show?.seasons
        .where((s) => s.resolvedEpisodeCount > s.watchedEpisodeCount)
        .firstOrNull;
    if (next != null &&
        next.episodesPending &&
        !failedSeasons.contains(next.seasonNumber)) {
      unawaited(loadSeason(next.seasonNumber));
    }
  }

  Future<bool> loadSeason(int number) {
    final current = show;
    final entry =
        current?.seasons.where((s) => s.seasonNumber == number).firstOrNull;
    if (_disposed || current == null || entry == null) {
      return Future.value(false);
    }
    if (!entry.episodesPending) return Future.value(true);
    final existing = _seasonLoads[number];
    if (existing != null) return existing;
    final owner = _generation, viewer = _viewer;
    bool valid() =>
        owns(owner, viewer) && show?.seasons.contains(entry) == true;
    Future<bool> fetch() async {
      try {
        final detail = await service.season(current.id, entry);
        if (!valid()) return false;
        change(() {
          show = show!.withEpisodeProgress(const {}, loadedSeason: detail);
        });
        return true;
      } catch (_) {
        if (valid()) change(() => failedSeasons.add(number));
        return false;
      }
    }

    late final Future<bool> flight;
    flight = fetch().whenComplete(() {
      if (identical(_seasonLoads[number], flight)) _seasonLoads.remove(number);
    });
    _seasonLoads[number] = flight;
    if (failedSeasons.contains(number)) {
      change(() => failedSeasons.remove(number));
    }
    return flight;
  }

  // Only an explicit cross-season preview needs earlier seasons. Keep successes
  // on failure and stop scheduling work if the sheet, show or viewer changes.
  Future<EpisodeCatchUp?> prepareCatchUp(
      int number, bool Function() active) async {
    final owner = _generation, viewer = _viewer;
    bool valid() => active() && owns(owner, viewer) && !progressBusy;
    if (!valid() || !await loadSeason(number)) return null;
    var next = 1;
    var failed = false;
    Future<void> earlier() async {
      while (valid() && !failed && next < number) {
        final season = next++;
        if (!await loadSeason(season)) failed = true;
      }
    }

    await Future.wait(List.generate(3, (_) => earlier()));
    if (!valid() || failed || show == null) return null;
    return EpisodeCatchUp(show!);
  }

  final Set<int> updatingEpisodeIds = {};
  final Set<int> updatingSeasonNumbers = {};
  bool updatingRange = false;
  bool get progressBusy =>
      updatingRange ||
      updatingEpisodeIds.isNotEmpty ||
      updatingSeasonNumbers.isNotEmpty ||
      detailsLoading;
  Timer? _undoTimer;
  VoidCallback? undoTick;
  void clearTickUndo() {
    _undoTimer?.cancel();
    undoTick = null;
  }

  void offerTickUndo(VoidCallback undo) {
    clearTickUndo();
    change(() => undoTick = undo);
    _undoTimer =
        Timer(const Duration(seconds: 10), () => change(clearTickUndo));
  }

  // Retain the wider activity refresh for catch-up as well as Home's TV rail.
  void _markRangeChanged() =>
      auth.markChanged(ActivityArea.showProgress, const {
        ActivityArea.diary,
        ActivityArea.profile,
        ActivityArea.recommendations,
        ActivityArea.challenges,
      });

  Future<EpisodeCatchUpReceipt?> saveRange(EpisodeRange range,
      {EpisodeCatchUpReceipt? undo}) async {
    final viewer = auth.dbUser?.id, original = show;
    final generation = _generation;
    if (viewer == null ||
        original == null ||
        !original.supportsEpisodeCatchUp ||
        progressBusy ||
        _disposed ||
        range.changes.isEmpty) {
      return null;
    }
    change(() {
      clearTickUndo();
      updatingRange = true;
    });
    try {
      final receipt =
          await service.catchUp(viewer, original.id, range, undo: undo);
      // Home still needs fresh progress if the viewer left the show mid-save.
      if (auth.dbUser?.id == viewer) _markRangeChanged();
      if (!owns(generation, viewer)) return null;
      change(() {
        show = show!.withEpisodeProgress({
          for (final e in range.changes)
            if (receipt.episodeIds.contains(e.id))
              e.id: e.withWatched(undo == null, null)
        });
        if (undo == null) selectedSeasonNumber = range.end.seasonNumber;
      });
      loadNextAfterProgress();
      if (undo != null && receipt.episodeIds.length != undo.episodeIds.length) {
        await retrySection('episodes');
      }
      return receipt;
    } catch (_) {
      if (owns(generation, viewer)) {
        // A lost reply or stale preview must not leave optimistic marks behind.
        _markRangeChanged();
        await retrySection('episodes');
      }
      rethrow;
    } finally {
      if (owns(generation, viewer)) change(() => updatingRange = false);
    }
  }

  bool detailsLoading = true;
  final detailErrors = <String>{},
      pendingDetails = <String>{},
      loadedDetails = <String>{};
  void change(VoidCallback update) {
    if (_disposed) return;
    update();
    notifyListeners();
  }

  bool owns(int generation, String? viewer) =>
      !_disposed && _generation == generation && auth.dbUser?.id == viewer;
  void _onAuthChanged() {
    if (_disposed || _viewer == auth.dbUser?.id) return;
    _viewer = auth.dbUser?.id;
    _reset();
    if (_rawId != null) unawaited(load(_rawId!));
  }

  void _reset() {
    clearTickUndo();
    updatingRange = false;
    _generation++;
    _listsGeneration++;
    show = null;
    episodeReminderEnabled = null;
    savingEpisodeReminder = false;
    episodeReminderFailed = false;
    extras = const [];
    isLoading = true;
    error = null;
    cast = [];
    hasMoreCast = false;
    crew = [];
    reviewPage = const TitleReviewPage([]);
    _reviewsRequested = false;
    _extrasRequest = null;
    _loadReviews = null;
    watchProviders = [];
    friendSummary = null;
    myListsContainingShow = [];
    listsContainingShowLoading = false;
    userProviderIds = {};
    userProviderMatchKeys = {};
    inWatchlist = false;
    isFavorite = false;
    userRating = null;
    userRecommendation = null;
    isRatingLoading = false;
    updatingAction = null;
    selectedSeasonNumber = null;
    _seasonLoads.clear();
    failedSeasons.clear();
    updatingEpisodeIds.clear();
    updatingSeasonNumbers.clear();
    loadedDetails.clear();
    pendingDetails.clear();
    detailErrors.clear();
    _retries.clear();
    _sectionVersions.clear();
    notifyListeners();
  }

  Future<void> retrySection(String name) async {
    if (!_disposed) await _retries[name]?.call();
  }

  Future<void> load(String rawId) async {
    if (_disposed) return;
    if ((updatingRange || savingEpisodeReminder) &&
        _rawId == rawId &&
        _viewer == auth.dbUser?.id) {
      return;
    }
    clearTickUndo();
    if (_rawId != rawId || _viewer != auth.dbUser?.id) _reset();
    _rawId = rawId;
    _viewer = auth.dbUser?.id;
    final refreshOverview = _extrasRequest != null;
    _extrasRequest = null;
    final generation = ++_generation, id = showId;
    if (id == null || id <= 0) {
      change(() {
        error = 'Invalid show ID.';
        isLoading = false;
      });
      return;
    }
    final user = auth.dbUser;
    bool current() => owns(generation, user?.id);
    change(() {
      error = null;
      extras = const [];
      isRatingLoading = false;
      updatingAction = null;
      _seasonLoads.clear();
      failedSeasons.clear();
      updatingEpisodeIds.clear();
      updatingSeasonNumbers.clear();
      detailsLoading = true;
      detailErrors.clear();
      pendingDetails.clear();
      _retries.clear();
      reviewsLoading = true;
      inWatchlist = containsShowId(user?.showWatchlist, id);
      isFavorite = containsShowId(user?.favoriteShows, id);
    });
    if (user == null) {
      final guestPicks = await GuestWatchlistStore.instance.read();
      if (!current()) return;
      change(() => inWatchlist = guestPicks.any((p) => p.key == 'show:$id'));
    }
    Future<void> section<T>(
        String name, Future<T> Function() fetch, void Function(T) apply) async {
      if (!current()) return;
      final version = (_sectionVersions[name] ?? 0) + 1;
      _sectionVersions[name] = version;
      _retries[name] = () => section(name, fetch, apply);
      bool valid() => current() && _sectionVersions[name] == version;
      change(() {
        pendingDetails.add(name);
        detailErrors.remove(name);
        if (name == 'episodes') detailsLoading = true;
        if (name == 'reviews') {
          reviewsLoading = true;
          reviewsFailed = false;
        }
      });
      try {
        final value = await fetch();
        if (valid()) {
          change(() {
            apply(value);
            loadedDetails.add(name);
          });
        }
      } catch (error) {
        if (valid()) {
          change(() {
            detailErrors.add(name);
            if (error is ApiException &&
                [401, 403].contains(error.statusCode)) {
              if (name == 'friend activity') friendSummary = null;
              if (name == 'your rating') {
                userRating = null;
                userRecommendation = null;
              }
              if (name == 'your services') {
                userProviderIds = {};
                userProviderMatchKeys = {};
              }
            }
          });
        }
      } finally {
        if (valid()) {
          change(() {
            pendingDetails.remove(name);
            if (name == 'episodes') detailsLoading = false;
            if (name == 'reviews') {
              reviewsLoading = false;
              reviewsFailed = detailErrors.contains(name);
            }
          });
        }
      }
    }

    _loadReviews = user == null
        ? null
        : () => section('reviews', () => service.reviews(id, user.id),
            (value) => reviewPage = value);
    Future<void>? reviewsTask;
    void refreshVisitedSections() {
      if (!current()) return;
      if (refreshOverview) unawaited(ensureOverview());
      if (user == null) {
        reviewsLoading = false;
        return;
      }
      if (_reviewsRequested) reviewsTask ??= ensureReviews();
    }

    // A successful show response can still report a temporary catalogue
    // outage. Retry that read once per load, never a watch or Undo request.
    var canRetryMetadata = true;
    Future<TvShow> fetchEpisodes() async {
      final version = _sectionVersions['episodes'];
      bool active() => current() && version == _sectionVersions['episodes'];
      var value = await service.details(id, user?.id);
      if (!active() || !value.episodeMetadataUnavailable) return value;
      if (show == null) {
        change(() {
          show = value;
          isLoading = false;
        });
        refreshVisitedSections();
      }
      if (canRetryMetadata) {
        canRetryMetadata = false;
        await Future<void>.delayed(const Duration(seconds: 1));
        if (!active()) return value;
        value = await service.details(id, user?.id);
      }
      if (value.episodeMetadataUnavailable) {
        throw StateError('Episode metadata is temporarily unavailable');
      }
      return value;
    }

    final details = section('episodes', fetchEpisodes, (TvShow value) {
      _seasonLoads.clear();
      failedSeasons.clear();
      show = value;
      episodeReminderEnabled =
          user == null ? null : value.episodeReminderEnabled;
      episodeReminderFailed = false;
      error = null;
      isLoading = false;
      selectedSeasonNumber = resolveSelectedSeasonNumber(value);
      unawaited(loadSeason(selectedSeasonNumber!));
      refreshVisitedSections();
    });
    final optional = <Future<void>>[
      details,
      section(
          'streaming services',
          () => service.providers(id, user?.watchProviderRegion ?? 'GB'),
          (value) => watchProviders = List.unmodifiable(value)),
      section('cast', () => service.credits(id), (value) {
        cast = List.unmodifiable(value.cast);
        hasMoreCast = value.hasMoreCast;
        crew = List.unmodifiable(value.crew);
      }),
      if (user != null) ...[
        section('your services', () => service.userProviders(user.id), (value) {
          userProviderIds = value.map((p) => p.id).toSet();
          userProviderMatchKeys = value.map((p) => p.matchKey).toSet();
        }),
        section('your rating', () => service.rating(id, user.id), (value) {
          userRating = (value?['rating'] as num?)?.toInt();
          userRecommendation = value?['recommendation'] as String?;
        }),
        section('friend activity', () => service.friends(id),
            (value) => friendSummary = value),
      ],
    ];
    // A partial index can render a title while its episode retry is in
    // flight. It still needs the public preview until a healthy index wins.
    bool needsPreview() =>
        current() && (show == null || show!.episodeMetadataUnavailable);
    Future<void> preview() async {
      try {
        final value =
            await service.preview(id, details: details, needed: needsPreview);
        if (value == null || !needsPreview()) return;
        change(() {
          show = value;
          isLoading = false;
        });
        refreshVisitedSections();
      } catch (_) {
        // The main response may still succeed.
      }
    }

    if (needsPreview()) {
      final fallback = preview();
      // A slow preview must not delay the rest of a successful page load.
      await Future.any([fallback, details]);
      if (current() && show == null) await Future.wait([fallback, details]);
      if (current() && show == null) {
        change(() {
          error = 'Couldn’t load this show. Please retry.';
          isLoading = false;
        });
      }
    }
    if (current() && user != null) {
      unawaited(loadListsContainingShow(user.id, id));
    }
    await Future.wait(optional);
    if (reviewsTask != null) await reviewsTask;
    if (refreshOverview && current()) await _extrasRequest;
  }

  Future<void> loadListsContainingShow(String viewer, int id) async {
    if (_disposed || auth.dbUser?.id != viewer || showId != id) return;
    final generation = _generation, version = ++_listsGeneration;
    bool current() =>
        owns(generation, viewer) && version == _listsGeneration && showId == id;
    change(() => listsContainingShowLoading = true);
    try {
      final value = await service.containingLists(viewer, id);
      if (current()) {
        change(() => myListsContainingShow = List.unmodifiable(value));
      }
    } catch (error) {
      if (current() &&
          error is ApiException &&
          [401, 403].contains(error.statusCode)) {
        change(() => myListsContainingShow = []);
      }
    } finally {
      if (current()) change(() => listsContainingShowLoading = false);
    }
  }

  Future<void> reloadReviews() => retrySection('reviews');
  void addReview(Review review) =>
      change(() => reviewPage = reviewPage.withReview(review));
  @override
  void dispose() {
    if (_disposed) return;
    clearTickUndo();
    _disposed = true;
    _generation++;
    auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  bool containsShowId(List<dynamic>? items, int showId) {
    if (items == null) return false;
    return items.any((item) {
      if (item is int) return item == showId;
      if (item is String) return int.tryParse(item) == showId;
      if (item is Map<String, dynamic>) {
        return item['showId'] == showId || item['id'] == showId;
      }
      return false;
    });
  }

  List<dynamic> updatedShowIdList(
    List<dynamic>? items,
    int showId,
    bool shouldContain,
  ) {
    final updated = (items ?? const <dynamic>[])
        .where((item) => !dynamicShowIdMatches(item, showId))
        .toList();
    if (shouldContain) {
      updated.add({
        'showId': showId,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        if (show?.id == showId) 'show': show!.toJson(),
      });
    }
    return updated;
  }

  bool dynamicShowIdMatches(dynamic item, int showId) {
    if (item is int) return item == showId;
    if (item is String) return int.tryParse(item) == showId;
    if (item is Map<String, dynamic>) {
      return item['showId'] == showId || item['id'] == showId;
    }
    return false;
  }

  int resolveSelectedSeasonNumber(TvShow show) {
    if (show.seasons.isEmpty) return 1;
    final current = selectedSeasonNumber;
    if (current != null &&
        show.seasons.any((season) => season.seasonNumber == current)) {
      return current;
    }

    final inProgress = show.seasons.where((season) {
      final total = season.resolvedEpisodeCount;
      return total > 0 &&
          season.watchedEpisodeCount > 0 &&
          season.watchedEpisodeCount < total;
    }).firstOrNull;
    if (inProgress != null) return inProgress.seasonNumber;

    final nextUnwatched = show.seasons.where((season) {
      final total = season.resolvedEpisodeCount;
      return total == 0 || season.watchedEpisodeCount < total;
    }).firstOrNull;
    if (nextUnwatched != null) return nextUnwatched.seasonNumber;

    return show.seasons.last.seasonNumber;
  }
}
