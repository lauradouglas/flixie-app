import '../../../watchlist/data/guest_watchlist_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/features/movies/presentation/controllers/movie_detail_sections_controller.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/models/movie_images.dart';
import 'package:flixie_app/models/movie_credits.dart';
import 'package:flixie_app/models/movie_friend_activity.dart';
import 'package:flixie_app/models/movie_friend_list_entry.dart';
import 'package:flixie_app/models/movie_list.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/features/movies/data/media_review_service.dart';
import 'package:flixie_app/models/review.dart';
import 'package:flixie_app/models/similar_movie.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watchlist_actions_controller.dart';
import '../../models/title_video.dart';

enum ListUpdateType { watchlist, watched, favorite }

/// Movie Detail data, progressive loading and persisted-action state.
class MovieDetailController extends ChangeNotifier {
  MovieDetailController(
      {required this.auth,
      required this.service,
      this.actions = WatchlistActionsController.instance}) {
    _sections = MovieDetailSectionsController(viewerId: () => auth.dbUser?.id)
      ..addListener(_publish);
  }
  final AuthProvider auth;
  final MovieService service;
  final WatchlistActionsController actions;
  late final MovieDetailSectionsController _sections;
  String? _rawId;
  int? get movieId => int.tryParse(_rawId ?? '');
  int _loadGeneration = 0;
  int get generation => _loadGeneration;
  bool _disposed = false;
  bool get isDisposed => _disposed;
  Map<String, String> get sectionStates => _sections.states;
  Map<String, Future<void> Function()> get sectionRetries => _sections.retries;
  Set<String> get loadedSections => _sections.loaded;

  Movie? movie;
  List<TitleVideo> extras = const [];
  Future<void>? _overviewRequest;

  Future<void> ensureOverview() {
    final id = movieId;
    if (_disposed ||
        id == null ||
        movie?.id != id ||
        _viewer != auth.dbUser?.id) {
      return Future.value();
    }
    return _overviewRequest ??= _loadOverview(id);
  }

  Future<void> _loadOverview(int id) async {
    await Future.wait([
      _optional(
          'extras',
          () => service.getExtras(id, auth.dbUser?.watchProviderRegion ?? 'GB'),
          (value) => extras = value),
      _optional('images', () => service.getMovieImages(id),
          (value) => movieImages = value),
    ]);
  }

  TitleReviewPage reviewPage = const TitleReviewPage([]);
  List<Review> get reviews => reviewPage.items;
  int? get reviewCount => loadedSections.contains('reviews')
      ? reviewPage.total
      : _previewReviewCount;
  bool get needsReviewFallback =>
      _viewer != null && !friendSummaryLoading && reviewCount == null;
  String? _viewer;
  bool _reviewsRequested = false;

  Future<void> ensureReviews() async {
    final viewer = _viewer;
    final id = movieId;
    if (_disposed ||
        viewer == null ||
        viewer != auth.dbUser?.id ||
        id == null ||
        movie == null ||
        _reviewsRequested) {
      return;
    }
    _reviewsRequested = true;
    await _optional(
        'reviews',
        () => service.getMovieReviews(id, userId: viewer),
        (value) => reviewPage = value);
  }

  List<SimilarMovie> similar = [];
  List<MovieCastMember> cast = [];
  bool hasMoreCast = false;
  MovieImages movieImages = const MovieImages();
  bool get movieImagesLoading => sectionStates['images'] == 'loading';
  Future<MovieImages?>? _galleryRequest;

  /// A scroll near the end and a tap can ask for the same gallery together.
  Future<MovieImages?> ensureFullGallery() {
    final id = movieId;
    if (_disposed ||
        id == null ||
        movie?.id != id ||
        movieImagesLoading ||
        _viewer != auth.dbUser?.id) {
      return Future.value(null);
    }
    if (!movieImages.hasMore) return Future.value(movieImages);
    return _galleryRequest ??= _loadGallery(id, _loadGeneration);
  }

  Future<MovieImages?> _loadGallery(int id, int generation) async {
    MovieImages? result;
    await _optional('gallery', () => service.getMovieGallery(id), (value) {
      result = movieImages = value;
    });
    if (_disposed || generation != _loadGeneration) return null;
    _galleryRequest = null;
    return _viewer == auth.dbUser?.id ? result : null;
  }

  List<WatchProvider> watchProviders = [];
  Set<int> userProviderIds = {};
  Set<String> userProviderMatchKeys = {};
  CrewMember? director;
  List<String> producers = [];
  List<String> writers = [];
  bool isLoading = true;
  String? error;
  bool inWatchlist = false;
  bool isWatched = false;
  bool isFavorite = false;
  int? userRating;
  ListUpdateType? currentlyUpdating;
  List<MovieFriendActivity> friendsActivity = [];
  int? _previewReviewCount;
  bool get friendSummaryLoading =>
      sectionStates['activity'] == 'loading' ||
      sectionStates['friend summary'] == 'loading';
  List<MovieList> myListsContainingMovie = [];
  List<MovieFriendListEntry> friendsListsContainingMovie = [];
  bool get listsContainingMovieLoading => sectionStates['lists'] == 'loading';
  List<MovieWatchEntry> movieWatchHistory = [];
  bool get watchHistoryLoading => sectionStates['history'] == 'loading';
  bool watchHistoryLoaded = false;

  void _publish() {
    if (!_disposed) notifyListeners();
  }

  void change(VoidCallback update) {
    if (_disposed) return;
    update();
    _publish();
  }

  Future<void> _optional<T>(
          String key, Future<T> Function() fetch, void Function(T) apply) =>
      _sections.load(key, fetch, apply);
  Future<void> refresh(String rawId) async {
    final id = int.tryParse(rawId);
    if (id != null) service.evictMovie(id);
    actions.invalidateViewerProviders();
    await load(rawId);
  }

  Future<void> load(String rawId) async {
    if (_disposed) return;
    final userId = auth.dbUser?.id;
    if (_rawId != rawId || _viewer != userId) {
      _viewer = userId;
      _reviewsRequested = false;
      movie = null;
      isLoading = true;
      currentlyUpdating = null;
    }
    _rawId = rawId;
    final generation = ++_loadGeneration;
    final refreshOverview = movie != null && _overviewRequest != null;
    _overviewRequest = null;
    _galleryRequest = null;
    final id = movieId;
    if (id == null || id <= 0) {
      change(() {
        error = 'Invalid film ID.';
        isLoading = false;
      });
      return;
    }
    final refreshReviews = _reviewsRequested;
    _reviewsRequested = false;
    change(() {
      error = null;
      extras = const [];
      _sections.begin(clearLoaded: movie == null);
      if (movie == null) {
        similar = [];
        cast = [];
        hasMoreCast = false;
        director = null;
        writers = [];
        producers = [];
        watchProviders = [];
        movieImages = const MovieImages();
        userRating = null;
        reviewPage = const TitleReviewPage([]);
        friendsActivity = [];
        _previewReviewCount = null;
        movieWatchHistory = [];
        watchHistoryLoaded = false;
        myListsContainingMovie = [];
        friendsListsContainingMovie = [];
        userProviderIds = {};
        userProviderMatchKeys = {};
      }
    });
    final core = service.getMovieById(id);
    final optional = <Future<void>>[
      // Start the reads used by the actions before the rest of the page.
      // Friend activity and list previews share the same in-flight request.
      if (userId != null) ...[
        loadWatchHistory(userId, id),
        loadListsContainingMovie(userId, id),
        loadFriendActivity(id, userId),
      ],
      _optional('similar', () => service.getMovieRecommendations(id),
          (value) => similar = value),
      _optional('credits', () => service.getMovieCredits(id, preview: true),
          (credits) {
        cast = credits.castMembers;
        hasMoreCast = credits.hasMoreCast == true;
        director = credits.crewMembers
            .where((crew) => crew.job == 'Director')
            .firstOrNull;
        producers = <String>{
          ...credits.crewMembers
              .where((crew) => crew.job == 'Executive Producer')
              .map((crew) => crew.name),
          ...credits.crewMembers
              .where((crew) => crew.job == 'Producer')
              .map((crew) => crew.name),
        }.toList();
        writers = credits.crewMembers
            .where((crew) =>
                crew.job == 'Screenplay' || crew.job == 'Head of Story')
            .map((crew) => crew.name)
            .toSet()
            .toList();
      }),
      _optional(
          'providers',
          () => service.getMovieWatchProviders(
              id, auth.dbUser?.watchProviderRegion ?? 'GB'),
          (value) => watchProviders = value),
      if (userId != null) ...[
        _optional('your providers', () => actions.getUserWatchProviders(userId),
            (value) {
          userProviderIds = value.map((provider) => provider.id).toSet();
          userProviderMatchKeys =
              value.map((provider) => provider.matchKey).toSet();
        }),
        _optional('rating', () => service.getUserMovieRating(id, userId),
            (value) {
          userRating = value.rating;
        }),
      ],
    ];
    try {
      final movie = await core;
      if (_disposed ||
          generation != _loadGeneration ||
          userId != auth.dbUser?.id) {
        return;
      }
      final guestPicks =
          userId == null ? await GuestWatchlistStore.instance.read() : null;
      if (_disposed ||
          generation != _loadGeneration ||
          userId != auth.dbUser?.id) {
        return;
      }
      change(() {
        this.movie = movie;
        final user = auth.dbUser;
        inWatchlist = user?.isMovieInWatchlist(id) ??
            (guestPicks?.any((p) => p.key == 'movie:$id') ?? false);
        isWatched = watchHistoryLoaded
            ? movieWatchHistory.isNotEmpty
            : user?.watchedMovies?.any(
                    (watch) => watch.movieId == id && watch.removed != true) ??
                false;
        isFavorite = user?.isMovieFavorite(id) ?? false;
        isLoading = false;
      });
    } catch (error) {
      if (_disposed ||
          generation != _loadGeneration ||
          userId != auth.dbUser?.id) {
        return;
      }
      change(() {
        this.error = error.toString();
        isLoading = false;
      });
    }
    // Refresh only the sections already visited on this title.
    if (!_disposed &&
        generation == _loadGeneration &&
        userId == auth.dbUser?.id &&
        movie != null) {
      optional.addAll([
        if (refreshOverview) ensureOverview(),
        if (refreshReviews) ensureReviews(),
      ]);
    }
    // Pull-to-refresh completes only once its optional work has settled.
    // Rendering above does not wait for it.
    await Future.wait(optional);
  }

  Future<void> loadWatchHistory(String userId, int id) =>
      _optional('history', () => actions.getMovieWatchHistory(userId, id),
          (value) {
        // The header, rewatch editor and history must agree on the latest watch.
        movieWatchHistory = [...value]..sort((a, b) {
            final left = DateTime.tryParse(a.watchedAt ?? '') ?? DateTime(0);
            final right = DateTime.tryParse(b.watchedAt ?? '') ?? DateTime(0);
            final byDate = right.compareTo(left);
            return byDate != 0
                ? byDate
                : (b.createdAt ?? '').compareTo(a.createdAt ?? '');
          });
        watchHistoryLoaded = true;
        isWatched = value.isNotEmpty;
      });

  Future<void> loadFriendActivity(int id, String userId) async {
    Future<void>? legacySummary;
    await _optional('activity', () => service.getMovieFriendDetails(id, userId),
        (detail) {
      friendsActivity = detail.activities;
      _previewReviewCount = detail.reviewCount;
      // Only start the legacy read after the section's viewer and generation
      // checks. Publish the activities even if the optional count fails.
      if (detail.legacy) legacySummary = loadFriendSummary(id);
    });
    await legacySummary;
  }

  Future<void> loadFriendSummary(int id) => _optional(
      'friend summary',
      () => service.getFriendSummary(id),
      (value) => _previewReviewCount = value.reviewCount);

  Future<void> loadListsContainingMovie(String userId, int id) async {
    await Future.wait([
      _optional('lists', () => actions.getMyListsContainingMovie(userId, id),
          (value) => myListsContainingMovie = value),
      _optional(
          'friend lists',
          () => actions.getFriendsListsContainingMovie(userId, id),
          (value) => friendsListsContainingMovie = value),
    ]);
  }

  @override
  void dispose() {
    _disposed = true;
    _sections.dispose();
    super.dispose();
  }
}
