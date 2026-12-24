import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';

/// Activity and list previews share one response. ApiClient shares pending
/// reads only, scoped to this viewer, session and movie refresh.
Future<({Iterable<Map<String, dynamic>> items, int? reviewCount, bool legacy})>
    movieFriendRows(int movieId, String userId) async {
  final data = await ApiClient.get('/movies/id/$movieId/friends-activity',
      queryParams: {'userId': userId, 'view': 'detail'},
      requestScope: 'movie-metadata:${MovieCacheService().revision}');
  // An older server ignores view and returns an array. A missing count on
  // the new response means it was unavailable, never that there are zero.
  final legacy = data is List;
  final items = legacy ? data : data['items'];
  final count = legacy ? null : data['reviewCount'];
  return (
    items: (items as List).whereType<Map<String, dynamic>>(),
    reviewCount: count is int && count >= 0 ? count : null,
    legacy: legacy,
  );
}
