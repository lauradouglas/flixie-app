import 'dart:convert';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/features/home/data/home_data_service.dart';
import '../../support/api_fixture.dart';

void main() {
  test(
      'Home reads film and series membership together without title enrichment',
      () async {
    var reads = 0;
    useApiFixture(MockClient((request) async {
      reads++;
      expect(request.url.path, '/users/fixture-viewer/watchlists');
      expect(request.url.queryParameters, {'membershipOnly': 'true'});
      return http.Response(
          jsonEncode({
            'movieWatchlistWithWatchedStatus': [
              {'movieId': 13, 'userId': 'fixture-viewer'},
              {'movieId': 14, 'removed': true},
            ],
            'showWatchlistWithWatchedStatus': [
              {'showId': 13, 'userId': 'fixture-viewer'},
              {'showId': 14, 'removed': true},
            ],
          }),
          200);
    }));
    expect(
        await const HomeDataService().watchlist('fixture-viewer'), {13, -13});
    expect(reads, 1);
  });

  test('explicit empty saved collections are a complete Home response',
      () async {
    useApiFixture(MockClient((_) async => http.Response(
        jsonEncode({
          'movieWatchlist': [],
          'showWatchlist': [],
        }),
        200)));
    expect(await const HomeDataService().watchlist('fixture-viewer'), isEmpty);
  });

  test('a refresh does not join the membership read started before an edit',
      () async {
    final earlier = Completer<http.Response>();
    var reads = 0;
    useApiFixture(MockClient((_) async {
      if (++reads == 1) return earlier.future;
      return http.Response(
          jsonEncode({
            'movieWatchlist': [
              {'movieId': 13}
            ],
            'showWatchlist': []
          }),
          200);
    }));
    final previous = const HomeDataService().watchlist('fixture-viewer');
    expect(await const HomeDataService().watchlist('fixture-viewer'), {13});
    expect(reads, 2);
    earlier.complete(http.Response(
        jsonEncode({'movieWatchlist': [], 'showWatchlist': []}), 200));
    expect(await previous, isEmpty);
  });

  for (final body in [
    {'movieWatchlistWithWatchedStatus': []},
    {'movieWatchlist': [], 'showWatchlist': 'invalid'},
    {
      'movieWatchlist': [],
      'showWatchlist': [
        {'showId': -13}
      ]
    },
    {
      'movieWatchlist': [
        {'movieId': 13, 'userId': 'another-viewer'}
      ],
      'showWatchlist': []
    },
  ]) {
    test('incomplete or invalid membership is an error: ${jsonEncode(body)}',
        () async {
      useApiFixture(
          MockClient((_) async => http.Response(jsonEncode(body), 200)));
      await expectLater(const HomeDataService().watchlist('fixture-viewer'),
          throwsFormatException);
    });
  }
}
