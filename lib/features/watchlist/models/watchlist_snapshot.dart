import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watched_movie.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

/// Saved titles and watched flags. This projection stays in Watchlist and is
/// never published as the account's complete diary/library collections.
class WatchlistSnapshot {
  WatchlistSnapshot(this.movies, this.shows, this.watchedMovieIds);
  final List<WatchlistMovie> movies;
  final List<Map<String, dynamic>> shows;
  final Set<int> watchedMovieIds;

  factory WatchlistSnapshot.fromJson(dynamic data, String owner) {
    if (data is! Map ||
        data['movieWatchlistWithWatchedStatus'] is! List ||
        data['showWatchlistWithWatchedStatus'] is! List) {
      throw const FormatException('Incomplete saved-title response');
    }
    final paged = data.containsKey('nextCursor');
    List<Map<String, dynamic>> rows(String key, String media) => [
          for (final row in data[key] as List)
            if (row is Map &&
                row['${media}Id'] is int &&
                row['${media}Id'] > 0 &&
                row['watched'] is bool &&
                row[media] is Map &&
                (!paged ||
                    (row[media]['id'] == row['${media}Id'] &&
                        row['removed'] != true)) &&
                (row['userId'] == null || row['userId'] == owner))
              Map<String, dynamic>.from(row)
                ..addAll(paged ? {'userId': owner, 'removed': false} : const {})
            else
              throw const FormatException('Invalid saved title'),
        ];
    final movies = rows('movieWatchlistWithWatchedStatus', 'movie');
    return WatchlistSnapshot(
        [for (final row in movies) WatchlistMovie.fromJson(row)],
        rows('showWatchlistWithWatchedStatus', 'show'),
        {
          for (final row in movies)
            if (row['watched'] == true) row['movieId'] as int
        });
  }

  User forSelection(User account) => account.copyWith(
        movieWatchlist: movies,
        showWatchlist: shows,
        watchedMovies: [
          for (final id in watchedMovieIds)
            WatchedMovie(id: '', userId: account.id, movieId: id)
        ],
        watchedShows: [
          for (final show in shows)
            if (show['watched'] == true)
              {'showId': show['showId'], 'removed': false}
        ],
      );
}
