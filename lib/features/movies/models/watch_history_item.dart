import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

/// One card per film or show. Only the selected film needs a full diary.
class WatchHistoryItem {
  WatchHistoryItem({
    required this.id,
    required this.title,
    this.posterPath,
    this.releaseDate,
    this.watchedAt,
    this.rating,
    this.watchCount,
    this.latest,
    this.reviewed = false,
  }) : date = DateTime.tryParse(watchedAt ?? '');

  final int id;
  final String title;
  final String? posterPath, releaseDate, watchedAt;
  final DateTime? date;
  final double? rating;
  final int? watchCount;
  final bool reviewed;
  final MovieWatchEntry? latest;

  static WatchHistoryItem? fromRow(Map<String, dynamic> row,
      {required bool shows}) {
    if (row['removed'] == true) return null;
    if (shows) {
      final show = row['show'] is Map ? row['show'] as Map : row;
      final id = int.tryParse('${row['showId'] ?? show['id']}');
      if (id == null) return null;
      return WatchHistoryItem(
          id: id,
          title: (show['title'] ?? row['title'] ?? 'Untitled show').toString(),
          posterPath: (show['posterPath'] ?? show['posterImgUrl'])?.toString(),
          watchedAt: (row['watchedAt'] ?? row['createdAt'])?.toString(),
          rating: double.tryParse('${row['rating']}'));
    }
    final raw = row['movie'];
    if (raw is! Map<String, dynamic> || raw['title'] is! String) return null;
    final movie = WatchlistMovieDetails.fromJson(raw);
    final id = int.tryParse('${row['movieId']}') ?? movie.id;
    if (id <= 0) return null;
    return WatchHistoryItem(
        id: id,
        title: movie.title,
        posterPath: movie.posterPath,
        releaseDate: movie.releaseDate,
        watchedAt: row['watchedAt'] as String?,
        rating: double.tryParse('${row['rating']}'),
        watchCount: row['watchCount'] as int?,
        reviewed: row['reviewed'] == true);
  }

  WatchHistoryItem updated(
          {MovieWatchEntry? watch, int? count, bool? hasReview}) =>
      WatchHistoryItem(
          id: id,
          title: title,
          posterPath: posterPath,
          releaseDate: releaseDate,
          watchedAt: watch == null ? watchedAt : watch.watchedAt,
          rating: watch == null ? rating : watch.rating,
          watchCount: count ?? watchCount,
          latest: watch ?? latest,
          reviewed: hasReview ?? reviewed);

  static int compareDate(WatchHistoryItem a, WatchHistoryItem b, String order) {
    final result = (a.date?.millisecondsSinceEpoch ?? 0)
        .compareTo(b.date?.millisecondsSinceEpoch ?? 0);
    return order == 'dateAsc' ? result : -result;
  }

  static void sort(List<WatchHistoryItem> items, String order) {
    if (order.startsWith('title')) {
      items.sort((a, b) => order == 'titleAsc'
          ? a.title.compareTo(b.title)
          : b.title.compareTo(a.title));
    } else {
      items.sort((a, b) => compareDate(a, b, order));
    }
  }
}
