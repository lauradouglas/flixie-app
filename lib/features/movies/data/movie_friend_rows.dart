import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';

/// Activity and list previews share one response. ApiClient shares pending
/// reads only, scoped to this viewer, session and movie refresh.
Future<Iterable<Map<String, dynamic>>> movieFriendRows(
    int movieId, String userId) async {
  final data = await ApiClient.get('/movies/id/$movieId/friends-activity',
      queryParams: {'userId': userId},
      requestScope: 'movie-metadata:${MovieCacheService().revision}');
  return (data as List).whereType<Map<String, dynamic>>();
}
