import 'package:flixie_app/models/movie_watch_entry.dart';

DateTime diaryDay(DateTime date) => DateTime(date.year, date.month, date.day);
DateTime diaryMonday(DateTime date) =>
    DateTime(date.year, date.month, date.day - date.weekday + 1);
DateTime? diaryWatchDay(MovieWatchEntry entry) {
  final parsed = DateTime.tryParse(entry.watchedAt ?? '');
  return parsed == null ? null : diaryDay(parsed.toLocal());
}

int diaryDaysBetween(DateTime a, DateTime b) =>
    DateTime.utc(a.year, a.month, a.day)
        .difference(DateTime.utc(b.year, b.month, b.day))
        .inDays;

/// Index actual viewings, preserving rewatches and keeping unknown dates separate.
class DiarySelection {
  DiarySelection(Iterable<MovieWatchEntry> entries,
      {Set<String> knownRewatches = const {}}) {
    final seen = <String>{};
    final dated = <({MovieWatchEntry entry, DateTime time})>[];
    for (final entry in entries) {
      if (entry.removed || !seen.add(entry.id)) continue;
      final time = DateTime.tryParse(entry.watchedAt ?? '');
      if (time == null) {
        undated.add(entry);
      } else {
        dated.add((entry: entry, time: time));
      }
    }
    dated.sort((a, b) {
      final order = a.time.compareTo(b.time);
      return order == 0 ? a.entry.id.compareTo(b.entry.id) : order;
    });
    final movies = <int>{};
    for (final (:entry, :time) in dated) {
      days.putIfAbsent(diaryDay(time.toLocal()), () => []).add(entry);
      if (!movies.add(entry.movieId) || knownRewatches.contains(entry.id)) {
        rewatches.add(entry.id);
      }
    }
  }
  final days = <DateTime, List<MovieWatchEntry>>{};
  final undated = <MovieWatchEntry>[];
  final rewatches = <String>{};
  List<MovieWatchEntry> week(DateTime date) => [
        for (int i = 0; i < 7; i++)
          ...?days[DateTime(date.year, date.month, date.day + i)]
      ];
}
