import 'package:flixie_app/features/watchlist/models/watchlist_show_entry.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Watchlist ratings', () {
    test('a detailed movie uses the title score for sorting and filtering', () {
      final movie = <String, dynamic>{
        'id': 348,
        'title': 'Alien',
        'genres': ['Horror'],
        'voteAverage': '9',
        'voteCount': 19,
        'tmdbVoteAverage': '8.2',
        'tmdbVoteCount': 17391,
      };
      final entry = WatchlistMovieDetails.fromJson(movie);
      expect(entry.voteAverage, 8.2);
      expect(WatchlistMovieDetails.fromJson(entry.toJson()).voteAverage, 8.2);
      movie['tmdbVoteAverage'] = null;
      expect(WatchlistMovieDetails.fromJson(movie).voteAverage, isNull);
      movie['voteCount'] = 20;
      expect(WatchlistMovieDetails.fromJson(movie).voteAverage, 9);
    });

    test('a compact TV score survives detail loading and the 20th rating', () {
      final compact = WatchlistShowEntry.fromJson({
        'showId': 247718,
        'show': {'title': 'MobLand', 'voteAverage': '8.7'},
      });
      expect(compact.voteAverage, 8.7);
      expect(
        compact.withShow(const TvShow(id: 247718, name: 'MobLand')).voteAverage,
        8.7,
      );
      final details = <String, dynamic>{
        'id': 247718,
        'title': 'MobLand',
        'voteAverage': '8.572',
        'tmdbRating': 8.7,
        'tmdbVoteCount': 1417,
        'flixieScore': 9,
        'flixieRatingCount': 19,
      };
      expect(compact.withShow(TvShow.fromJson(details)).voteAverage, 8.7);
      details['flixieRatingCount'] = 20;
      expect(compact.withShow(TvShow.fromJson(details)).voteAverage, 9);
      expect(
        WatchlistShowEntry.fromJson({'show': details}).voteAverage,
        9,
      );
    });
  });
}
