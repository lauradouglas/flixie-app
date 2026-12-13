import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';

/// Today's viewing and the preceding thirteen local calendar days.
/// A new log timestamp never makes an old or undated viewing recent.
DateTime? homeRecentDiaryDay(MovieWatchEntry entry, {DateTime? now}) {
  if (entry.removed) return null;
  final watched = DateTime.tryParse(entry.watchedAt ?? '')?.toLocal();
  final current = (now ?? DateTime.now()).toLocal();
  if (watched == null || watched.isAfter(current)) return null;
  final age = DateTime.utc(current.year, current.month, current.day)
      .difference(DateTime.utc(watched.year, watched.month, watched.day))
      .inDays;
  return age >= 0 && age < 14
      ? DateTime(watched.year, watched.month, watched.day)
      : null;
}

/// Only genuine saved, unwatched films with usable title data enter Home.
List<WatchlistMovieDetails> homeSavedFilms(User user) {
  final entries = (user.movieWatchlist ?? const <WatchlistMovie>[])
      .where((entry) =>
          entry.userId == user.id &&
          entry.removed != true &&
          entry.movie != null &&
          !user.isMovieWatched(entry.movieId))
      .toList()
    ..sort((a, b) => (b.createdAt ?? '').compareTo(a.createdAt ?? ''));
  final seen = <int>{};
  return [
    for (final entry in entries)
      if (seen.add(entry.movieId)) entry.movie!
  ];
}
