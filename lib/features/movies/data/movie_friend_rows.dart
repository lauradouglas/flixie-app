import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';

/// Activity and list previews share one response. ApiClient shares pending
/// reads only, scoped to this viewer, session and movie refresh.
Future<({Iterable<Map<String, dynamic>> items, int? reviewCount, bool legacy})>
    movieFriendRows(int movieId, String userId) async {
  final session = ApiClient.sessionGeneration;
  final scope = 'movie-metadata:${MovieCacheService().revision}';
  final rows = <dynamic>[];
  int? count;
  var offset = 0;
  var listOffset = 0;
  while (true) {
    final data = await ApiClient.get('/movies/id/$movieId/friends-activity',
        queryParams: {
          'userId': userId,
          'view': 'detail',
          if (offset != 0) 'offset': '$offset',
          if (listOffset != 0) 'listOffset': '$listOffset',
        },
        requestScope: scope);
    if (ApiClient.sessionGeneration != session) {
      throw StateError('Viewer changed');
    }
    if (data is List && offset == 0 && listOffset == 0) {
      return (
        items: data.whereType<Map<String, dynamic>>(),
        reviewCount: null,
        legacy: true
      );
    }
    if (data is! Map || data['items'] is! List) {
      throw const FormatException('Invalid friend activity');
    }
    if (offset == 0 && listOffset == 0) {
      final total = data['reviewCount'];
      if (total is int && total >= 0) count = total;
    }
    rows.addAll(data['items'] as List);
    // Some groups of friends have no activity. Only the server knows
    // whether another friendship or list page remains.
    final next = data['nextOffset'], lists = data['nextListOffset'];
    if (lists == null && next == null) break;
    if (lists is int && lists > listOffset && next == null) {
      listOffset = lists;
    } else if (next is int && next > offset && lists == null) {
      offset = next;
      listOffset = 0;
    } else {
      throw const FormatException('Invalid friend activity continuation');
    }
  }
  return (
    items: rows.whereType<Map<String, dynamic>>(),
    reviewCount: count,
    legacy: false
  );
}
