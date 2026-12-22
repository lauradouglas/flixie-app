import 'lru_cache.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/models/movie_credits.dart';
import 'package:flixie_app/models/similar_movie.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/core/utils/app_logger.dart';

/// Bounded metadata caches. Daily movie expiry leaves a fallback for database
/// outages until the entry is replaced, evicted or explicitly cleared.
class MovieCacheService {
  static final MovieCacheService _instance =
      MovieCacheService.withClock(DateTime.now);
  factory MovieCacheService() => _instance;
  MovieCacheService.withClock(this._now);
  final DateTime Function() _now;

  final _movieCache = LruCache<int, _CachedMovie>(150);
  final _creditsCache = LruCache<int, _CachedCredits>(100);
  final _recommendationsCache = LruCache<int, _CachedRecommendations>(100);
  final _trendingMoviesCache = LruCache<String, _CachedTrendingMovies>(16);
  final _watchProvidersCache = LruCache<String, _CachedWatchProviders>(300);

  int _revision = 0;
  int get revision => _revision;

  // ---- Movie Caching ----

  /// Get a movie from cache if it exists and was cached today
  Movie? getMovie(int movieId) {
    final cached = _movieCache[movieId];
    return cached != null && _isToday(cached.timestamp) ? cached.movie : null;
  }

  /// Returns the cached movie regardless of age (stale-while-revalidate /
  /// error-fallback). Returns null only when no cached entry exists at all.
  Movie? getStaleCachedMovie(int movieId) => _movieCache[movieId]?.movie;

  /// Cache a movie with the current timestamp
  void cacheMovie(Movie movie) {
    final now = _now();
    _movieCache[movie.id] = _CachedMovie(
      movie: movie.copyWith(reviews: const []),
      timestamp: now,
    );
    logger.d('Cached movie ${movie.id} (${movie.title})');
  }

  // ---- Credits Caching ----

  /// Get credits from cache if they exist and were cached today
  MovieCredits? getCredits(int movieId) {
    final cached = _creditsCache[movieId];
    if (cached == null) {
      return null;
    }

    if (_isToday(cached.timestamp)) {
      return cached.credits;
    }

    logger.d('Removing stale credits cache for movie $movieId');
    _creditsCache.remove(movieId);
    return null;
  }

  /// Cache movie credits with the current timestamp
  void cacheCredits(int movieId, MovieCredits credits) {
    final now = _now();
    _creditsCache[movieId] = _CachedCredits(
      credits: credits,
      timestamp: now,
    );
    logger.d('Cached credits for movie $movieId');
  }

  // ---- Recommendations Caching ----

  /// Get recommendations from cache if they exist and were cached today
  List<SimilarMovie>? getRecommendations(int movieId) {
    final cached = _recommendationsCache[movieId];
    if (cached == null) {
      return null;
    }

    if (_isToday(cached.timestamp)) {
      return cached.recommendations;
    }

    logger.d('Removing stale recommendations cache for movie $movieId');
    _recommendationsCache.remove(movieId);
    return null;
  }

  /// Cache movie recommendations with the current timestamp
  void cacheRecommendations(int movieId, List<SimilarMovie> recommendations) {
    final now = _now();
    _recommendationsCache[movieId] = _CachedRecommendations(
      recommendations: recommendations,
      timestamp: now,
    );
    logger.d(
        'Cached ${recommendations.length} recommendations for movie $movieId');
  }

  // ---- Trending Movies Caching ----

  /// Trending rankings are refreshed after 15 minutes.
  List<MovieShort>? getTrendingMovies(String timeWindow) {
    final cached = _trendingMoviesCache[timeWindow];
    if (cached == null) {
      return null;
    }

    if (_now().difference(cached.timestamp) < const Duration(minutes: 15)) {
      return cached.movies;
    }

    logger.d('Removing stale trending movies cache ($timeWindow)');
    _trendingMoviesCache.remove(timeWindow);
    return null;
  }

  /// Cache trending movies with the current timestamp
  void cacheTrendingMovies(String timeWindow, List<MovieShort> movies) {
    final now = _now();
    _trendingMoviesCache[timeWindow] = _CachedTrendingMovies(
      movies: movies,
      timestamp: now,
    );
    logger.d('Cached ${movies.length} trending movies ($timeWindow)');
  }

  // ---- Watch Providers Caching ----

  /// Key used to look up cached watch providers: "<movieId>:<region>".
  static String _watchProvidersKey(int movieId, String region) =>
      '$movieId:$region';

  /// Returns cached watch providers for [movieId] + [region] if fetched today.
  List<WatchProvider>? getWatchProviders(int movieId, String region) {
    final cached = _watchProvidersCache[_watchProvidersKey(movieId, region)];
    if (cached == null) return null;

    if (_isToday(cached.timestamp)) {
      return cached.providers;
    }

    logger.d('Removing stale watch providers cache for movie $movieId/$region');
    _watchProvidersCache.remove(_watchProvidersKey(movieId, region));
    return null;
  }

  /// Cache watch providers for [movieId] + [region].
  void cacheWatchProviders(
      int movieId, String region, List<WatchProvider> providers) {
    _watchProvidersCache[_watchProvidersKey(movieId, region)] =
        _CachedWatchProviders(
      providers: providers,
      timestamp: _now(),
    );
    logger.d(
        'Cached ${providers.length} watch providers for movie $movieId/$region');
  }

  // ---- Cache Management ----

  /// A watch or rating affects the film score, not cast, offers or similar films.
  void evictMovieCore(int movieId) {
    _revision++;
    _movieCache.remove(movieId);
  }

  void evictMovie(int movieId) {
    evictMovieCore(movieId);
    _creditsCache.remove(movieId);
    _recommendationsCache.remove(movieId);
    _watchProvidersCache.removeWhere((key, _) => key.startsWith('$movieId:'));
  }

  void clearCache() {
    _revision++;
    final movieCount = _movieCache.length;
    final creditsCount = _creditsCache.length;
    final recommendationsCount = _recommendationsCache.length;
    final trendingCount = _trendingMoviesCache.length;
    final watchProvidersCount = _watchProvidersCache.length;

    _movieCache.clear();
    _creditsCache.clear();
    _recommendationsCache.clear();
    _trendingMoviesCache.clear();
    _watchProvidersCache.clear();

    logger.d(
        'Cleared all cache ($movieCount movies, $creditsCount credits, $recommendationsCount recommendations, $trendingCount trending, $watchProvidersCount watch-provider entries)');
  }

  /// Clear only stale cache entries (older than today)
  void clearStaleCache() {
    final beforeMovies = _movieCache.length;
    final beforeCredits = _creditsCache.length;
    final beforeRecommendations = _recommendationsCache.length;
    final beforeTrending = _trendingMoviesCache.length;
    final beforeWatchProviders = _watchProvidersCache.length;

    _movieCache.removeWhere((_, cached) => !_isToday(cached.timestamp));
    _creditsCache.removeWhere((_, cached) => !_isToday(cached.timestamp));
    _recommendationsCache
        .removeWhere((_, cached) => !_isToday(cached.timestamp));
    _trendingMoviesCache
        .removeWhere((_, cached) => !_isToday(cached.timestamp));
    _watchProvidersCache
        .removeWhere((_, cached) => !_isToday(cached.timestamp));

    final removedMovies = beforeMovies - _movieCache.length;
    final removedCredits = beforeCredits - _creditsCache.length;
    final removedRecommendations =
        beforeRecommendations - _recommendationsCache.length;
    final removedTrending = beforeTrending - _trendingMoviesCache.length;
    final removedWatchProviders =
        beforeWatchProviders - _watchProvidersCache.length;
    final totalRemoved = removedMovies +
        removedCredits +
        removedRecommendations +
        removedTrending +
        removedWatchProviders;

    if (totalRemoved > 0) {
      logger.d(
          'Removed $totalRemoved stale entries ($removedMovies movies, $removedCredits credits, $removedRecommendations recommendations, $removedTrending trending, $removedWatchProviders watch-provider entries)');
    }
  }

  /// Get cache statistics
  Map<String, dynamic> getCacheStats() {
    final stats = {
      'movies': _movieCache.length,
      'credits': _creditsCache.length,
      'recommendations': _recommendationsCache.length,
      'trending': _trendingMoviesCache.length,
      'watchProviders': _watchProvidersCache.length,
      'total': _movieCache.length +
          _creditsCache.length +
          _recommendationsCache.length +
          _trendingMoviesCache.length +
          _watchProvidersCache.length,
    };

    logger.d(
        'Cache stats: ${stats['movies']} movies, ${stats['credits']} credits, ${stats['recommendations']} recommendations, ${stats['trending']} trending, ${stats['watchProviders']} watch-provider entries');
    return stats;
  }

  // ---- Helper Methods ----

  bool _isToday(DateTime timestamp) {
    final now = _now();
    return now.year == timestamp.year &&
        now.month == timestamp.month &&
        now.day == timestamp.day;
  }
}

class _CachedMovie {
  final Movie movie;
  final DateTime timestamp;

  _CachedMovie({
    required this.movie,
    required this.timestamp,
  });
}

class _CachedCredits {
  final MovieCredits credits;
  final DateTime timestamp;

  _CachedCredits({
    required this.credits,
    required this.timestamp,
  });
}

class _CachedRecommendations {
  final List<SimilarMovie> recommendations;
  final DateTime timestamp;

  _CachedRecommendations({
    required this.recommendations,
    required this.timestamp,
  });
}

class _CachedTrendingMovies {
  final List<MovieShort> movies;
  final DateTime timestamp;

  _CachedTrendingMovies({
    required this.movies,
    required this.timestamp,
  });
}

class _CachedWatchProviders {
  final List<WatchProvider> providers;
  final DateTime timestamp;

  _CachedWatchProviders({
    required this.providers,
    required this.timestamp,
  });
}
