import 'package:flixie_app/models/movie_watch_entry.dart';

class RewatchReflection {
  const RewatchReflection(
      {required this.watchEntryId,
      required this.previousWatchEntryId,
      required this.body});
  final String watchEntryId, previousWatchEntryId, body;
  factory RewatchReflection.fromJson(Map<String, dynamic> json) =>
      RewatchReflection(
        watchEntryId: json['watchEntryId'] as String,
        previousWatchEntryId: json['previousWatchEntryId'] as String,
        body: json['body'] as String,
      );
}

/// Only compare actual, dated watches belonging to this person and film.
MovieWatchEntry? previousWatchFor(
    MovieWatchEntry current, List<MovieWatchEntry> history) {
  final date = DateTime.tryParse(current.watchedAt ?? '');
  if (date == null || current.removed) return null;
  final earlier = history.where((entry) {
    final previousDate = DateTime.tryParse(entry.watchedAt ?? '');
    return entry.id != current.id &&
        !entry.removed &&
        entry.userId == current.userId &&
        entry.movieId == current.movieId &&
        previousDate != null &&
        previousDate.isBefore(date);
  }).toList()
    ..sort((a, b) =>
        DateTime.parse(b.watchedAt!).compareTo(DateTime.parse(a.watchedAt!)));
  return earlier.firstOrNull;
}
