import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import '../models/watch_history_item.dart';

typedef WatchHistoryPage = ({
  List<WatchHistoryItem> items,
  int total,
  String? nextCursor,
  bool paged,
});

class WatchHistoryService {
  const WatchHistoryService();

  Future<WatchHistoryPage> read(String userId,
      {required bool shows,
      required String query,
      required String sort,
      String? cursor}) async {
    final kind = shows ? 'shows' : 'movies';
    final data =
        await ApiClient.get('/users/$userId/$kind/watched', queryParams: {
      'page': 'true',
      'limit': '40',
      'sort': sort,
      if (query.isNotEmpty) 'q': query,
      if (cursor != null) 'cursor': cursor,
    });
    final page = data is Map<String, dynamic> ? data : null;
    final rows = (page == null ? data : page['items']) as List;
    final items = <WatchHistoryItem>[];
    for (final row in rows.whereType<Map<String, dynamic>>()) {
      if (row['userId'] != null && row['userId'] != userId) continue;
      final item = WatchHistoryItem.fromRow(row, shows: shows);
      if (item != null) items.add(item);
    }
    return (
      items: items,
      total: page?['total'] as int? ?? items.length,
      nextCursor: page?['nextCursor'] as String?,
      paged: page != null
    );
  }

  // Existing servers ignore page=true and return an array. Show those titles
  // first, then join two account reads once, regardless of library size.
  Future<List<WatchHistoryItem>> enrichLegacyFilms(
      String userId, List<WatchHistoryItem> items) async {
    final (watches, reviews) = await (
      UserService.getUserMovieWatches(userId),
      UserService.getUserMovieReviews(userId)
    ).wait;
    final reviewed = {
      for (final review in reviews)
        if (review.userId == userId) review.movieId
    };
    final counts = <int, int>{};
    final latest = <int, MovieWatchEntry>{};
    for (final watch in watches) {
      if (watch.userId != userId || watch.removed) continue;
      counts[watch.movieId] = (counts[watch.movieId] ?? 0) + 1;
      latest.putIfAbsent(watch.movieId, () => watch);
    }
    return [
      for (final item in items)
        item.updated(
            watch: latest[item.id],
            count: counts[item.id],
            hasReview: reviewed.contains(item.id))
    ];
  }

  Future<List<MovieWatchEntry>> filmWatches(String userId, int movieId) async {
    final watches = await UserService.getMovieWatchHistory(userId, movieId);
    return watches
        .where((w) => w.userId == userId && w.movieId == movieId && !w.removed)
        .toList();
  }
}
