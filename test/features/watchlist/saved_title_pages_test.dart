import 'dart:async';
import 'dart:convert';

import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/offline_library/data/offline_library_data_service.dart';
import 'package:flixie_app/features/watchlist/data/watchlist_data_service.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watchlist_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'watchlist_loading_test.dart'
    show OpeningAuth, account, drain, savedTitles;

Map<String, dynamic> page(
        {List<int> movies = const [],
        List<int> shows = const [],
        String? next}) =>
    {
      'ownerId': account.id,
      'nextCursor': next,
      'movieWatchlistWithWatchedStatus': [
        for (final id in movies)
          {
            'movieId': id,
            'id': 'film-$id',
            'createdAt': '2026-01-01',
            'watched': id == 348,
            'movie': {
              'id': id,
              'title': id == 348 ? 'Alien' : 'Movie $id',
              'genres': ['Horror'],
              'runtime': 117,
              'voteAverage': '8.4'
            }
          }
      ],
      'showWatchlistWithWatchedStatus': [
        for (final id in shows)
          {
            'showId': id,
            'id': 'show-$id',
            'watched': id == 401,
            'show': {
              'id': id,
              'title': 'Series $id',
              'genres': ['Drama'],
              'episodeRuntime': 49,
              'firstAirDate': '2023-01-01',
              'posterPath': '/series.jpg',
              'numberOfSeasons': 2
            }
          }
      ]
    };

http.Response reply(Object data) => http.Response(jsonEncode(data), 200,
    headers: {'content-type': 'application/json'});

void main() {
  late OpeningAuth auth;
  late WatchlistController controller;
  setUp(() {
    auth = OpeningAuth();
    controller = WatchlistController(auth: auth, scheduleAfterFrame: (_) {});
  });
  tearDown(() {
    controller.dispose();
    auth.dispose();
    ApiClient.useClientForTesting(null);
  });

  test(
      'search and watched filters span the whole library with overlapping movie and show IDs',
      () async {
    final cursors = <String?>[];
    ApiClient.useClientForTesting(MockClient((request) async {
      final q = request.url.queryParameters;
      expect(q['view'], 'saved');
      expect(q['includeDetails'], 'true');
      cursors.add(q['cursor']);
      return reply(switch (q['cursor']) {
        null =>
          page(movies: List.generate(400, (i) => i + 1), next: 'movie:400'),
        'movie:400' => page(movies: [401], shows: [348], next: 'show:348'),
        'show:348' => page(shows: [401]),
        _ => throw StateError('Unexpected cursor'),
      });
    }));
    await controller.refreshWatchlist();
    expect(cursors, [null, 'movie:400', 'show:348']);
    expect(controller.allWatchlist, hasLength(401));
    expect(controller.allWatchlist.first.userId, account.id);
    expect(controller.allWatchlist.first.movie!.voteAverage, 8.4);
    expect(controller.allShowWatchlist.last.runtime, 49);
    expect(controller.allShowWatchlist.last.genres, ['Drama']);
    controller.setSearchQuery('Series 401');
    expect(controller.visibleItems.single, controller.allShowWatchlist.last);
    controller.setSearchQuery('');
    controller.updateFilters((f) => f.tab = 3);
    expect(
        controller.visibleItems,
        unorderedEquals(
            [controller.allWatchlist[347], controller.allShowWatchlist.last]));
    expect(auth.current.movieWatchlist, isNull);
  });

  test('search finds film 501 when the server returns offset pages', () async {
    final offsets = <String?>[];
    ApiClient.useClientForTesting(MockClient((request) async {
      final query = request.url.queryParameters;
      expect(query['includeDetails'], 'true');
      final offset = query['offset'];
      offsets.add(offset);
      final data = page(
          movies: offset == null ? List.generate(500, (i) => i + 1) : [501])
        ..remove('ownerId')
        ..remove('nextCursor');
      if (offset == null) data['nextOffset'] = 500;
      return reply(data);
    }));
    await controller.refreshWatchlist();
    expect(offsets, [null, '500']);
    expect(controller.allWatchlist, hasLength(501));
    controller.setSearchQuery('Movie 501');
    expect(controller.visibleItems.single, controller.allWatchlist.last);
    expect(controller.allWatchlist.last.movieId, 501);
  });

  test(
      'a bad later page preserves the ready snapshot and retry starts from scratch',
      () async {
    var reads = 0;
    ApiClient.useClientForTesting(MockClient((request) async {
      reads++;
      return reply(switch (reads) {
        1 => savedTitles(),
        2 => page(movies: [1], next: 'movie:1'),
        3 => page(movies: [1], next: 'movie:1'),
        4 => page(movies: [2]),
        _ => throw StateError('Unexpected read')
      });
    }));
    await controller.refreshWatchlist();
    expect(controller.allWatchlist.single.movieId, 348);
    await controller.refreshWatchlist();
    expect(controller.loadError, isNotNull);
    expect(controller.allWatchlist.single.movieId, 348);
    await controller.refreshWatchlist();
    expect(reads, 4);
    expect(controller.allWatchlist.single.movieId, 2);
    expect(controller.loadError, isNull);
  });

  test(
      'a superseding edit stops a late page before it can request the next cursor',
      () async {
    final gate = Completer<http.Response>();
    final reads = <String?>[];
    ApiClient.useClientForTesting(MockClient((request) async {
      reads.add(request.url.queryParameters['cursor']);
      if (reads.length == 1) return gate.future;
      return reply(page(movies: [2]));
    }));
    controller.loadWatchlist();
    await drain();
    auth.activityVersion++;
    controller.onUserChanged();
    await drain();
    gate.complete(reply(page(movies: [1], next: 'movie:1')));
    await drain();
    expect(reads, [null, null]);
    expect(controller.allWatchlist.single.movieId, 2);
  });

  test(
      'a partial read cannot switch to a legacy response or accept foreign or inconsistent rows',
      () async {
    for (final bad in [
      savedTitles(),
      {...page(), 'ownerId': 'other'},
      page(movies: [2], next: 'movie:9'),
      page(next: 'show:2'),
      page(movies: [4, 3]),
      page(movies: [2])..remove('nextCursor'),
      page(movies: [2])
        ..['movieWatchlistWithWatchedStatus'][0]['userId'] = 'other',
      page(movies: [2])
        ..['movieWatchlistWithWatchedStatus'][0]['movie']['id'] = 3,
    ]) {
      var reads = 0;
      ApiClient.useClientForTesting(MockClient((request) async {
        reads++;
        return reply(reads == 1 ? page(movies: [1], next: 'movie:1') : bad);
      }));
      await expectLater(
          const WatchlistDataService()
              .getSavedTitles(account.id, current: () => true),
          throwsFormatException);
      expect(reads, 2);
    }
  });

  test('offline snapshots include later pages and stop at an account switch',
      () async {
    var current = true;
    var reads = 0;
    ApiClient.useClientForTesting(MockClient((request) async {
      reads++;
      return reply(request.url.queryParameters.containsKey('cursor')
          ? page(shows: [401])
          : page(movies: [348], next: 'movie:348'));
    }));
    const offline = OfflineLibraryDataService();
    final user = await offline.savedTitles(account, current: () => current);
    expect(user.movieWatchlist!.single.movieId, 348);
    expect(user.showWatchlist!.single['showId'], 401);
    expect(user.watchedShows!.single['showId'], 401);
    current = false;
    await expectLater(
        offline.savedTitles(account, current: () => current), throwsStateError);
    expect(reads, 3);
  });
}
