import 'dart:convert';

import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/collections/collection_watchlist.dart';
import 'package:flixie_app/features/collections/movie_collection.dart';
import 'package:flixie_app/features/collections/movie_collection_card.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import '../../movie_collections_test.dart' show fixture;
import '../../support/api_fixture.dart';
import '../../support/watchlist_auth.dart';

class _Viewer extends TestAuth {
  final updates = <List<WatchlistMovie>>[];
  @override
  void markActivityChanged() => activityVersion++;

  @override
  void updateUserList({
    List<WatchlistMovie>? movieWatchlist,
    List<dynamic>? showWatchlist,
    List<dynamic>? watchedMovies,
    List<dynamic>? watchedShows,
    List<dynamic>? favoriteMovies,
    List<dynamic>? favoriteShows,
    List<dynamic>? favoritePeople,
  }) {
    updates.add(movieWatchlist!);
    ids = movieWatchlist.map((row) => row.movieId).toList();
  }
}

Map<String, dynamic> _row(int id) => {
      'id': 'entry-$id',
      'userId': 'viewer',
      'movieId': id,
      'removed': false,
    };

http.Response _receipt(List<int> saved, [List<int> failed = const []]) =>
    http.Response(
        jsonEncode({
          'saved': saved.map(_row).toList(),
          'failedMovieIds': failed,
        }),
        200);

List<int> _ids(http.Request request) =>
    (jsonDecode(request.body)['movieIds'] as List).cast<int>();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
      'card reads a public preview and Watch the rest retries only missing films',
      (tester) async {
    ApiClient.setToken('fictional');
    addTearDown(() => ApiClient.setToken(null));
    final reads = <Uri>[];
    final writes = <List<int>>[];
    final auth = _Viewer()..ids = [3];
    addTearDown(auth.dispose);
    useApiFixture(MockClient((request) async {
      if (request.method == 'GET') {
        reads.add(request.url);
        if (request.url.queryParameters['view'] == 'preview') {
          expect(request.headers.containsKey('Authorization'), isFalse);
          return http.Response(
              jsonEncode({
                'films': [
                  {'id': 1, 'title': 'First'},
                  {'id': 2, 'title': 'Second'},
                  {'id': 3, 'title': 'Third'}
                ]
              }),
              200);
        }
        expect(request.headers['Authorization'], 'Bearer fictional');
        return http.Response(
            jsonEncode({...fixture(), 'watchlistBatchSize': 25}), 200);
      }
      expect(request.method, 'POST');
      expect(request.url.path, '/users/viewer/movies/watchlist');
      expect(request.url.queryParameters, {'receipt': 'true'});
      writes.add(_ids(request));
      return writes.length == 1 ? _receipt([2], [5]) : _receipt([5]);
    }));
    await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: const MaterialApp(
            home: Scaffold(
                body: MovieCollectionCard(collection: {
          'id': 10,
          'name': 'The Avengers Collection'
        })))));
    await tester.pumpAndSettle();
    expect(reads.single.queryParameters, {'view': 'preview'});
    expect(find.byKey(const ValueKey('collection-preview-2')), findsOneWidget);
    await tester.tap(find.text('The Avengers Collection'));
    await tester.pumpAndSettle();
    expect(reads.last.queryParameters, isEmpty);
    expect(find.text('2 of 4 released films watched'), findsOneWidget);
    Future<void> tap(String label) async {
      await tester.scrollUntilVisible(find.text(label), 150,
          scrollable: find.byType(Scrollable).last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await tap('Watch this collection');
    await tap('Add 2 films to watchlist');
    expect(writes, [
      [2, 5]
    ]);
    expect(auth.ids, [3, 2]);
    expect(auth.activityVersion, 1);
    expect(auth.updates.single.last.movie!.title, 'Avengers: Age of Ultron');
    expect(find.textContaining('Some films couldn’t'), findsOneWidget);
    await tap('Add 1 film to watchlist');
    expect(writes, [
      [2, 5],
      [5]
    ]);
    expect(auth.ids, [3, 2, 5]);
    expect(auth.activityVersion, 2);
    expect(find.text('Remaining films on your watchlist'), findsOneWidget);
    expect(reads, hasLength(2));
  });

  test('52 selected films take three writes with no user or library refetch',
      () async {
    final requests = <List<int>>[];
    useApiFixture(MockClient((request) async {
      requests.add(_ids(request));
      return _receipt(requests.last.reversed.toList());
    }));
    final ids = List.generate(52, (i) => i + 1);
    final saved = await saveCollectionFilms('viewer', [...ids, 1],
        batchSize: 100, isCurrent: () => true);
    expect(requests.map((page) => page.length), [25, 25, 2]);
    expect(requests.expand((page) => page), ids);
    expect(saved.keys, unorderedEquals(ids));
  });

  test('an account change suppresses late saves and remaining pages', () async {
    var calls = 0;
    var current = true;
    useApiFixture(MockClient((request) async {
      calls++;
      current = false;
      return _receipt(_ids(request));
    }));
    final saved = await saveCollectionFilms('viewer', [1, 2, 3],
        batchSize: 2, isCurrent: () => current);
    expect(calls, 1);
    expect(saved, isEmpty);
  });

  test('failed or contradictory receipts never trigger a second write path',
      () async {
    final replies = [
      http.Response('{}', 503),
      _receipt([3, 3]),
      _receipt([5], [5, 6]),
      _receipt([7, 90]),
      _receipt([9]),
      http.Response(
          jsonEncode({
            'saved': [
              {..._row(11), 'userId': 'other'},
              _row(12)
            ],
            'failedMovieIds': []
          }),
          200),
      _receipt([13, 14]),
    ];
    var calls = 0;
    useApiFixture(MockClient((request) async => replies[calls++]));
    final saved = await saveCollectionFilms(
        'viewer', List.generate(14, (i) => i + 1),
        batchSize: 2, isCurrent: () => true);
    expect(calls, 7);
    expect(saved.keys, [13, 14]);
  });

  test('a server ignoring the preview option only decodes three films',
      () async {
    useApiFixture(MockClient((request) async => http.Response(
        jsonEncode({
          'films': [...(fixture()['films'] as List).take(3), null],
        }),
        200)));
    expect(
        (await MovieCollection.preview(10)).map((film) => film.id), [1, 2, 3]);
  });
}
