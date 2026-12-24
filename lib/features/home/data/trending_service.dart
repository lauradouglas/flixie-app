import 'package:flixie_app/models/show.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';

typedef HomeTrendingPage = ({List<MovieShort> movies, bool detailsPending});

class TrendingService {
  @visibleForTesting
  static void clearSessionCacheForTesting() {
    _mixedCache.clear();
    _mixedRequests.clear();
    _showsCache.clear();
    _movieRequests.clear();
  }

  static final _cache = MovieCacheService();
  static final _movieRequests = <String, Future<List<MovieShort>>>{};

  /// Per-timeWindow cache for trending shows (same day-level TTL as movies).
  static final Map<String, _CachedTrendingShows> _showsCache = {};

  static final Map<String, Future<List<MovieShort>>> _mixedRequests = {};
  static final Map<String, (DateTime, List<MovieShort>)> _mixedCache = {};
  static Future<List<MovieShort>> getTrendingMedia(
      {String timeWindow = 'day', bool refresh = false}) async {
    final cached = _mixedCache[timeWindow];
    if (!refresh &&
        cached != null &&
        DateTime.now().difference(cached.$1) < const Duration(hours: 6)) {
      return cached.$2;
    }
    final pending = _mixedRequests[timeWindow];
    if (pending != null) return pending;
    final request = _fetchMixed(timeWindow);
    _mixedRequests[timeWindow] = request;
    try {
      return await request;
    } finally {
      if (identical(_mixedRequests[timeWindow], request)) {
        _mixedRequests.remove(timeWindow);
      }
    }
  }

  static Future<List<MovieShort>> _fetchMixed(String timeWindow) async {
    final data = await ApiClient.get('/trending/all/$timeWindow');
    final media = (data as List)
        .whereType<Map<String, dynamic>>()
        .where((item) => const {'MOVIE', 'SHOW', 'movie', 'tv'}
            .contains(item['mediaType'] ?? item['media_type']))
        .map(MovieShort.fromJson)
        .toList(growable: false);
    _mixedCache[timeWindow] = (DateTime.now(), List.unmodifiable(media));
    return media;
  }

  // Home alone opts into an early response. Other surfaces and older servers
  // keep the ordinary movie array. ApiClient shares concurrent session GETs.
  static Future<HomeTrendingPage> homeMovies(String scope,
      {bool refresh = false}) async {
    final key = 'home:${ApiClient.sessionGeneration}:$scope';
    final cached = refresh ? null : _cache.getTrendingMovies(key);
    if (cached != null) return (movies: cached, detailsPending: false);
    final data = await ApiClient.get('/trending/movie/day?preview=true',
        requestScope: scope);
    final preview = data is Map<String, dynamic> ? data : null;
    final movies = _movies(preview == null ? data : preview['items']);
    final pending = preview?['detailsPending'] == true && movies.isNotEmpty;
    if (!pending) _cache.cacheTrendingMovies(key, movies);
    return (movies: movies, detailsPending: pending);
  }

  static Future<List<MovieShort>> homeDetails(String scope) async {
    final data =
        await ApiClient.get('/trending/movie/day', requestScope: scope);
    return _movies(data);
  }

  static List<MovieShort> _movies(dynamic data) => (data as List)
      .map((e) => MovieShort.fromJson(e as Map<String, dynamic>))
      .where((movie) => !movie.isShow)
      .toList();

  static Future<List<MovieShort>> getTrendingMovies(
      {String timeWindow = 'day', bool refresh = false}) async {
    // Check cache first
    final cachedTrending =
        refresh ? null : _cache.getTrendingMovies(timeWindow);
    if (cachedTrending != null) {
      return cachedTrending;
    }

    final pending = _movieRequests[timeWindow];
    if (pending != null) return pending;
    final request = _fetchMovies(timeWindow);
    _movieRequests[timeWindow] = request;
    try {
      return await request;
    } finally {
      if (identical(_movieRequests[timeWindow], request)) {
        _movieRequests.remove(timeWindow);
      }
    }
  }

  static Future<List<MovieShort>> _fetchMovies(String timeWindow) async {
    final data = await ApiClient.get('/trending/movie/$timeWindow');
    final movies = _movies(data);
    _cache.cacheTrendingMovies(timeWindow, movies);
    return movies;
  }

  static Future<List<TvShow>> getTrendingShows(
      {String timeWindow = 'week'}) async {
    final cached = _showsCache[timeWindow];
    if (cached != null && cached.isValidToday) {
      return cached.shows;
    }

    final data = await ApiClient.get('/trending/show/$timeWindow');
    final shows = (data as List<dynamic>)
        .map((e) => TvShow.fromJson(e as Map<String, dynamic>))
        .toList();

    _showsCache[timeWindow] =
        _CachedTrendingShows(shows: shows, timestamp: DateTime.now());

    return shows;
  }
}

class _CachedTrendingShows {
  final List<TvShow> shows;
  final DateTime timestamp;

  _CachedTrendingShows({required this.shows, required this.timestamp});

  bool get isValidToday {
    final now = DateTime.now();
    return now.year == timestamp.year &&
        now.month == timestamp.month &&
        now.day == timestamp.day;
  }
}
