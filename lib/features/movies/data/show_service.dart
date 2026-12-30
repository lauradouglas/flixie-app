import 'package:flixie_app/core/api/collection_pages.dart';
import 'dart:async';
import 'package:flixie_app/core/api/retry_read.dart';
import 'package:flixie_app/features/movies/data/media_review_service.dart';
import 'package:flixie_app/models/friend_recommendation.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/core/api/api_client.dart';

class ShowService {
  static int _continueRevision = 0;
  static void invalidateContinueWatching() => _continueRevision++;
  static Future<List<({int id, String title, String? poster})>>
      getRecommendations(int id) async {
    final data = await ApiClient.get('/shows/$id/recommendations');
    return [
      for (final row in (data as List).whereType<Map>())
        if (row['id'] is int && row['title'] is String)
          (
            id: row['id'] as int,
            title: row['title'] as String,
            poster: row['poster'] as String?
          )
    ];
  }

  static Future<List<TvShow>> getTopRatedShows() async {
    final data = await ApiClient.get('/shows/top_rated');
    return (data as List<dynamic>)
        .map((item) => TvShow.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<List<ContinueWatchingShow>> getContinueWatching(
    String userId, {
    int limit = 10,
  }) async {
    final data = await ApiClient.get(
      '/users/$userId/shows/continue-watching',
      queryParams: {'limit': '$limit'},
      requestScope: 'continue-watching:$_continueRevision',
    );
    return (data as List<dynamic>)
        .map((item) => ContinueWatchingShow.fromJson(
              item as Map<String, dynamic>,
            ))
        .toList();
  }

  static Future<void> dismissContinueWatching(
    String userId,
    int showId,
  ) async {
    await ApiClient.delete('/users/$userId/shows/$showId/continue-watching');
    invalidateContinueWatching();
  }

  static Future<TvShow> getShowSummary(int id) async {
    final cached = cachedSummary(id, forDetail: true);
    if (cached != null) return cached;
    final generation = _summaryGeneration;
    final data =
        await ApiClient.get('/shows/id/$id', queryParams: {'summary': 'true'});
    if (data is! Map<String, dynamic>) throw StateError('Show unavailable');
    final show = TvShow.fromJson(data);
    if (generation == _summaryGeneration &&
        show.id == id &&
        show.seasons.isEmpty &&
        show.episodes.isEmpty &&
        show.friendSummary == null &&
        show.friendActivity.isEmpty &&
        show.watchedEpisodeCount == null) {
      _rememberSummary(show, detailOnly: true);
    }
    return show;
  }

  static void _rememberSummary(TvShow show, {bool detailOnly = false}) {
    if (show.name == 'Unknown Show') return;
    // A compact detail preview lacks some /by-ids fields such as runtime.
    // Never replace a richer library entry that arrived while it was loading.
    if (detailOnly && cachedSummary(show.id) != null) return;
    _summaries[show.id] =
        (show: show, at: DateTime.now(), detailOnly: detailOnly);
    while (_summaries.length > 200) {
      _summaries.remove(_summaries.keys.first);
    }
  }

  static Future<TvShow> getShowById(int id,
      {String? userId,
      bool seasonIndex = false,
      bool includeFriendSummary = true,
      bool includeTrailers = true}) async {
    final data = await ApiClient.get(
      '/shows/id/$id',
      queryParams: {
        if (userId != null) 'userId': userId,
        if (seasonIndex) 'seasonIndex': 'true',
        if (!includeFriendSummary) 'includeFriendSummary': 'false',
        if (!includeTrailers) 'includeTrailers': 'false',
      },
    );
    return TvShow.fromJson(data as Map<String, dynamic>);
  }

  static Future<void> updateEpisodeProgress({
    required String userId,
    required int showId,
    required int episodeId,
    required bool watched,
    bool recordWatchDate = true,
    String? watchedAt,
    String? expectedUpdatedAt,
    int? rating,
  }) async {
    final result = await ApiClient.patch(
      '/users/$userId/shows/$showId/episodes/$episodeId/progress',
      body: {
        'watched': watched,
        if (watched && !recordWatchDate) 'recordWatchDate': false,
        if (expectedUpdatedAt != null) 'expectedUpdatedAt': expectedUpdatedAt,
        if (watchedAt != null) 'watchedAt': watchedAt,
        if (rating != null) 'rating': rating,
      },
    );
    if (expectedUpdatedAt != null &&
        (result is! Map || result['applied'] != true)) {
      throw StateError('Episode progress changed');
    }
  }

  static Future<void> updateSeasonProgress({
    required String userId,
    required int showId,
    required int seasonNumber,
    required bool watched,
    String? watchedAt,
  }) async {
    await ApiClient.patch(
      '/users/$userId/shows/$showId/seasons/$seasonNumber/progress',
      body: {
        'watched': watched,
        if (watchedAt != null) 'watchedAt': watchedAt,
      },
    );
  }

  static final _summaries =
      <int, ({TvShow show, DateTime at, bool detailOnly})>{};
  static final _summaryLoads = <int, Future<TvShow?>>{};

  static TvShow? cachedSummary(int id, {bool forDetail = false}) {
    final entry = _summaries[id];
    if (entry == null ||
        DateTime.now().difference(entry.at) > const Duration(minutes: 10)) {
      _summaries.remove(id);
      return null;
    }
    return entry.detailOnly && !forDetail ? null : entry.show;
  }

  static void clearSummaryCache() {
    _summaryGeneration++;
    _summaries.clear();
    _summaryLoads.clear();
  }

  static int _summaryGeneration = 0;

  /// Public metadata only. Shared by startup warming and watchlist pages.
  static Future<List<TvShow>> getShowsByIds(List<int> ids) async {
    final unique = ids.where((id) => id > 0).toSet();
    final missing = unique
        .where(
            (id) => cachedSummary(id) == null && !_summaryLoads.containsKey(id))
        .toList();
    final generation = _summaryGeneration;
    final pending = <int, Completer<TvShow?>>{};
    for (final id in missing) {
      final completer = Completer<TvShow?>();
      pending[id] = completer;
      _summaryLoads[id] = completer.future;
    }
    final waits = [
      for (final id in unique)
        if (cachedSummary(id) case final show?)
          Future<TvShow?>.value(show)
        else
          _summaryLoads[id]!,
    ];
    if (missing.isNotEmpty) {
      unawaited(() async {
        for (var start = 0; start < missing.length; start += 25) {
          final chunk = missing.skip(start).take(25).toList();
          final found = <int, TvShow>{};
          try {
            if (generation == _summaryGeneration) {
              final data =
                  await ApiClient.post('/shows/by-ids', body: {'ids': chunk});
              for (final row in data as List<dynamic>) {
                final show = TvShow.fromJson(row as Map<String, dynamic>);
                if (chunk.contains(show.id)) found[show.id] = show;
              }
            }
          } catch (_) {
            // A missing result remains retryable; callers retain their fallback.
          }
          for (final id in chunk) {
            final show = found[id];
            if (generation == _summaryGeneration) {
              if (show != null) _rememberSummary(show);
              _summaryLoads.remove(id);
            }
            pending[id]!
                .complete(generation == _summaryGeneration ? show : null);
          }
        }
      }());
    }
    return (await Future.wait(waits)).whereType<TvShow>().toList();
  }

  static Future<void> warmLibrarySummaries(Iterable<dynamic> entries) async {
    final ids = entries
        .whereType<Map>()
        .where((entry) => entry['removed'] != true)
        .map((entry) => int.tryParse(
            '${entry['showId'] ?? (entry['show'] as Map?)?['id']}'))
        .whereType<int>()
        .where((id) => id > 0)
        .toSet()
        .take(20)
        .toList();
    if (ids.isNotEmpty) await getShowsByIds(ids);
  }

  static Future<TvShowCredits> getShowCredits(int showId,
      {bool preview = false}) async {
    final data = await getCollection('/shows/$showId/credits',
        fields: creditFields,
        queryParams: {'view': preview ? 'detail' : 'full'});
    if (data is List<dynamic>) {
      return TvShowCredits(
        cast: data
            .whereType<Map<String, dynamic>>()
            .map(TvShowCredit.fromJson)
            .toList(growable: false),
      );
    }
    final credits = TvShowCredits.fromJson(data as Map<String, dynamic>);
    if (!preview && credits.hasMoreCast) {
      throw const FormatException('Incomplete show cast');
    }
    return credits;
  }

  static Future<Map<String, dynamic>> addShowRating(
      int showId, String userId, int rating,
      {String? recommendation}) async {
    final data = await ApiClient.post(
      '/shows/$showId/add/rating',
      body: {
        'userId': userId,
        'rating': rating,
        'recommendation': recommendation
      },
    );
    return data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>?> getUserShowRating(
      int showId, String userId) async {
    final data = await ApiClient.post('/shows/$showId/user/rating',
        body: {'userId': userId});
    return data is Map<String, dynamic> ? data : null;
  }

  static Future<void> addToWatchlist(String userId, int showId) async {
    await ApiClient.post('/users/$userId/show/watchlist/$showId');
  }

  static Future<void> removeFromWatchlist(String userId, int showId) async {
    await ApiClient.delete('/users/$userId/show/watchlist/$showId');
  }

  static Future<Map<String, dynamic>> addToFavourites(
      String userId, int showId) async {
    final data = await ApiClient.post('/users/$userId/show/favorite/$showId');
    return Map<String, dynamic>.from(data as Map);
  }

  static Future<void> removeFromFavourites(String userId, int showId) async {
    await ApiClient.delete('/users/$userId/show/favorite/$showId');
  }

  static Future<TitleReviewPage> getShowReviews(int showId, {String? userId}) =>
      MediaReviewService.getReviews(ReviewMediaType.show, showId,
          userId: userId);

  static Future<Map<int, FriendRecommendationResponse>>
      getFriendRecommendations(Iterable<int> showIds,
          {bool Function()? isCurrent,
          void Function(Map<int, FriendRecommendationResponse>)?
              onProgress}) async {
    final ids = showIds.where((id) => id > 0).toSet().toList();
    final results = <int, FriendRecommendationResponse>{};
    for (var start = 0; start < ids.length; start += 25) {
      if (isCurrent != null && !isCurrent()) break;
      final chunk = ids.skip(start).take(25).toList();
      try {
        final data = await retryRead(
            () => ApiClient.post('/shows/friend-recommendations',
                body: {'showIds': chunk}),
            isCurrent: isCurrent);
        for (final item in data['items'] as List) {
          try {
            final id =
                int.parse((item['showId'] ?? item['movieId']).toString());
            if (chunk.contains(id)) {
              results[id] = FriendRecommendationResponse.fromJson(
                  Map<String, dynamic>.from(item as Map));
            }
          } catch (_) {
            /* Keep valid titles in a partially malformed response. */
          }
        }
      } catch (error) {
        if (error is ApiException &&
            (error.statusCode == 401 || error.statusCode == 403)) {
          rethrow;
        }
      }
      if (isCurrent == null || isCurrent()) {
        onProgress?.call(Map.unmodifiable(results));
      }
    }
    return results;
  }

  static final _providerCache =
      <String, ({DateTime fetchedAt, List<WatchProvider> providers})>{};

  static Future<TvShowFriendSummary?> getFriendSummary(int showId) async {
    final data = await ApiClient.get('/shows/$showId/friend-summary',
        queryParams: const {'includeReviewCount': 'true'});
    return data is Map<String, dynamic>
        ? TvShowFriendSummary.fromJson(data)
        : null;
  }

  static Future<List<WatchProvider>> getShowWatchProviders(
    int showId,
    String region,
  ) async {
    final cached = cachedShowWatchProviders(showId, region);
    if (cached != null) return cached;
    final data = await ApiClient.get('/shows/$showId/$region/watch/providers');
    final providers = parseWatchProviderOffers(data);
    cacheShowWatchProviders(showId, region, providers);
    return providers;
  }

  static List<WatchProvider>? cachedShowWatchProviders(
      int showId, String region) {
    final cached = _providerCache['$region:$showId'];
    return cached != null &&
            DateTime.now().difference(cached.fetchedAt) <
                const Duration(hours: 1)
        ? cached.providers
        : null;
  }

  static void cacheShowWatchProviders(
      int showId, String region, List<WatchProvider> providers) {
    final cacheKey = '$region:$showId';
    if (_providerCache.length >= 256) {
      _providerCache.remove(_providerCache.keys.first);
    }
    _providerCache[cacheKey] =
        (fetchedAt: DateTime.now(), providers: providers);
  }
}
