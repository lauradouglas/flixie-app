import 'dart:convert';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/features/home/data/home_data_service.dart';
import 'package:flixie_app/features/movies/data/movie_friend_rows.dart';
import 'package:flixie_app/features/movies/data/show_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> library(int offset, String revision) => {
      'id': 'viewer',
      'username': 'casey',
      'externalId': 'fixture',
      'libraryPageRevision': revision,
      if (offset < 1000) 'nextLibraryOffset': offset + 500,
      'movieWatchlist': List.generate(
          offset < 1000 ? 500 : 7,
          (i) => {
                'id': 'saved-${i + offset}',
                'movieId': i + offset + 1,
                'userId': 'viewer'
              }),
      'favoritePeople': offset == 0
          ? [
              {'id': 1, 'name': 'Casey'}
            ]
          : [],
      for (final key in [
        'watchedMovies',
        'watchedShows',
        'showWatchlist',
        'favoriteMovies',
        'favoriteShows',
        'favoriteGenres'
      ])
        key: [],
    };

Future<T> fixture<T>(Future<T> Function() run, Object Function(Uri) respond) =>
    http.runWithClient(
        run,
        () => MockClient(
            (req) async => http.Response(jsonEncode(respond(req.url)), 200)));

int start(Uri uri) => int.parse(uri.queryParameters['offset'] ?? '0');

void main() {
  test('all eight collections finish before the offline revision is accepted',
      () async {
    final calls = <int>[];
    final user = await fixture(
        () =>
            UserService.getUserByExternalId('fixture', libraryInfo: 'revision'),
        (url) {
      expect(url.queryParameters['libraryInfo'], 'revision');
      calls.add(start(url));
      return library(start(url), calls.length == 1 ? 'before' : 'after');
    });
    expect(calls, [0, 500, 0, 500, 1000]);
    expect(user.libraryRevision, 'after');
    expect(user.movieWatchlist!.map((row) => row.movieId),
        orderedEquals(List.generate(1007, (i) => i + 1)));
    expect(user.favoritePeople, hasLength(1));
    expect(user.hasLibrarySnapshot, isTrue);
  });

  test(
      'rejects a changed account, missing collections and bad continuation offsets',
      () async {
    for (final invalid in [
      {'id': 'other'},
      {'watchedShows': null},
      {'nextLibraryOffset': 500}
    ]) {
      await expectLater(
          fixture(
              () => UserService.getUserById('viewer'),
              (url) => {
                    ...library(start(url), 'one'),
                    if (start(url) > 0) ...invalid
                  }),
          throwsFormatException);
    }
  });

  test('probe the exact boundary without duplicating an old server response',
      () async {
    for (final legacy in [false, true]) {
      final calls = <int>[];
      final shows =
          await fixture(() => UserService.getUserWatchedShows('viewer'), (url) {
        final offset = start(url);
        calls.add(offset);
        return !legacy && offset == 1000
            ? []
            : List.generate(500, (i) => {'id': (legacy ? 0 : offset) + i});
      });
      expect(calls, legacy ? [0, 500] : [0, 500, 1000]);
      expect(shows.last['id'], legacy ? 499 : 999);
    }
  });

  test('mixed list detail retains the show after 500 movies', () async {
    final items = await fixture(
        () => UserService.getMovieListMovies('viewer', 'mixed'), (url) {
      expect(url.queryParameters['compact'], 'true');
      return {
        'items': start(url) == 0
            ? List.generate(500, (i) => {'id': 'm$i', 'movieId': i + 1})
            : [
                {'id': 'last', 'showId': 1416}
              ]
      };
    });
    expect(items, hasLength(501));
    expect(items.where((row) => row.showId == 1416), hasLength(1));
  });

  test('Home recognises a saved film beyond the ID-only page', () async {
    final ids =
        await fixture(() => const HomeDataService().watchlist('viewer'), (url) {
      expect(url.queryParameters['membershipOnly'], 'true');
      final offset = start(url);
      return {
        'movieWatchlist': List.generate(
            offset == 0 ? 5000 : 1, (i) => {'movieId': offset + i + 1}),
        'showWatchlist': []
      };
    });
    expect(ids, hasLength(5001));
    expect(ids, contains(5001));
  });

  test(
      'friend details continue over empty friendship windows and multiple list pages',
      () async {
    final result = await fixture(() => movieFriendRows(348, 'viewer'), (url) {
      if (start(url) == 0) {
        return {'items': [], 'nextOffset': 500, 'reviewCount': 3};
      }
      if (url.queryParameters['listOffset'] == null) {
        return {
          'items': [
            {'id': 'B'}
          ],
          'nextListOffset': 100
        };
      }
      return {
        'items': [
          {'id': 'C'}
        ]
      };
    });
    expect(result.items.map((row) => row['id']), ['B', 'C']);
    expect(result.reviewCount, 3);
  });

  test('TV credits use the supplied offset, retaining every cast member',
      () async {
    final result = await fixture(() => ShowService.getShowCredits(348), (url) {
      expect(url.queryParameters['view'], 'full');
      final offset = start(url);
      return {
        'cast': List.generate(offset == 0 ? 327 : 200,
            (i) => {'id': i + offset + 1, 'name': 'Actor $i'}),
        'crew': [],
        if (offset == 0) 'nextOffset': 327
      };
    });
    expect(result.cast, hasLength(527));
    expect(result.cast.last.id, 527);
  });
}
