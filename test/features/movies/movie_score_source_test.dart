import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/models/movie.dart';

void main() {
  test('film uses TMDB below 20 distinct raters and FlixScore from 20', () {
    final movie = Movie.fromJson({
      'id': 348,
      'title': 'Alien',
      'tmdbVoteAverage': 8.2,
      'tmdbVoteCount': 10000,
      'voteAverage': 9.1,
      'voteCount': 19
    });
    expect(movie.displayScore, 8.2);
    expect(movie.displayScoreSource, 'TMDB');
    final threshold = movie.copyWith(voteCount: 20);
    expect(threshold.displayScore, 9.1);
    expect(threshold.displayScoreSource, 'FlixScore');
    expect(Movie.fromJson(threshold.toJson()).displayScore, 9.1);
    expect(threshold.copyWith(voteCount: 19).displayScore, 8.2);
  });
  test('missing TMDB is never replaced by a below-threshold local score', () {
    expect(
        const Movie(id: 348, title: 'Alien', voteAverage: 9, voteCount: 19)
            .displayScore,
        isNull);
  });
}
