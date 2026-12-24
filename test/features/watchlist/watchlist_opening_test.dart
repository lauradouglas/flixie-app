import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/watchlist_screen.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watchlist_movie_row.dart';
import '../home/support/startup_handoff_fixture.dart';
import 'watchlist_loading_test.dart' show savedTitles;

http.Response response(Object data, [int status = 200]) =>
    http.Response(jsonEncode(data), status,
        headers: {'content-type': 'application/json'});

Future<void> watchlistOpeningJourney(WidgetTester tester,
    {double textScale = 1, bool paged = false}) async {
  final fixture = StartupHandoffFixture();
  await fixture.install();
  addTearDown(fixture.dispose);
  final narrow = Completer<http.Response>();
  final tail = Completer<http.Response>();
  final requests = <http.Request>[];
  ApiClient.useClientForTesting(MockClient((request) async {
    requests.add(request);
    if (request.url.path.endsWith('/watchlists')) {
      if (paged && request.url.queryParameters['cursor'] == 'movie:348') {
        return tail.future;
      }
      return narrow.future;
    }
    if (request.url.path.endsWith('/friend-recommendations')) {
      return response({'items': []});
    }
    if (request.method == 'POST' &&
        request.url.path == '/media/watch-providers/batch') {
      final body = jsonDecode(request.body);
      return response({
        'region': body['region'],
        'items': [
          for (final item in body['titles'])
            {
              ...item as Map,
              'providers': {'stream': [], 'rent': [], 'buy': []}
            }
        ]
      });
    }
    if (request.method != 'GET') {
      throw StateError('Unexpected fixture write: ${request.url.path}');
    }
    if (request.url.path.endsWith('/watch-soon')) {
      return response({'items': []});
    }
    if (request.url.path.endsWith('/watch-providers')) {
      return response({'watchProviders': []});
    }
    return response([]);
  }));
  fixture.router.go('/watchlist');
  await tester.pumpWidget(fixture.app(reduced: true, textScale: textScale));
  fixture.resolveSession();
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(find.byType(WatchlistScreen), findsOneWidget);
  // This fixture disables the automatic startup warmer. Start the actual
  // shared hydration explicitly, independently of the Watchlist read.
  final libraryLoading = fixture.auth.ensureLibraryLoaded();
  expect(find.text('Loading your library…'), findsNothing);
  expect(find.text('No saved titles yet'), findsNothing);
  expect(fixture.auth.libraryReady, isFalse);
  final data = savedTitles();
  (data['movieWatchlistWithWatchedStatus'] as List).single['userId'] =
      fixture.auth.dbUser!.id;
  if (paged) {
    final owner = fixture.auth.dbUser!.id;
    final alien = (data['movieWatchlistWithWatchedStatus'] as List).single;
    alien.remove('userId');
    alien['createdAt'] = '2026-11-01';
    narrow.complete(
        response({...data, 'ownerId': owner, 'nextCursor': 'movie:348'}));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('watchlist-cards')), findsNothing);
    expect(find.text('No saved titles yet'), findsNothing);
    tail.complete(response({
      'ownerId': owner,
      'nextCursor': null,
      'movieWatchlistWithWatchedStatus': [
        {
          'id': 'second',
          'movieId': 999,
          'watched': false,
          'createdAt': '2026-01-01',
          'movie': {'id': 999, 'title': 'The Odyssey'}
        }
      ],
      'showWatchlistWithWatchedStatus': [],
    }));
  } else {
    narrow.complete(response(data));
  }
  final readyAt = tester.binding.clock.now();
  await tester.pump();
  await tester.pump();
  expect(find.byKey(const ValueKey('watchlist-cards')), findsOneWidget);
  final bodyReadyAfterMs =
      tester.binding.clock.now().difference(readyAt).inMilliseconds;
  expect(fixture.auth.libraryReady, isFalse);
  expect(fixture.auth.dbUser!.favoriteMovies, isNull);
  expect(fixture.auth.dbUser!.watchedMovies, isNull);
  final scrollable = find
      .descendant(
          of: find.byKey(const ValueKey('watchlist-cards')),
          matching: find.byType(Scrollable))
      .first;
  final alienRow = find.byWidgetPredicate(
      (w) => w is WatchlistMovieRow && w.watchlistItem.movieId == 348);
  await tester.scrollUntilVisible(alienRow, 200,
      scrollable: scrollable, maxScrolls: 30);
  final row =
      tester.widget<WatchlistMovieRow>(find.byType(WatchlistMovieRow).first);
  expect(row.watchlistItem.movie?.title, 'Alien');
  expect(row.isWatched, isTrue);
  if (paged) {
    final laterRow = find.byWidgetPredicate(
        (w) => w is WatchlistMovieRow && w.watchlistItem.movieId == 999);
    await tester.scrollUntilVisible(laterRow, 200,
        scrollable: scrollable, maxScrolls: 30);
    final later = tester.widget<WatchlistMovieRow>(laterRow);
    expect(later.watchlistItem.movie?.title, 'The Odyssey');
    expect(later.isWatched, isFalse);
  }
  await tester.pump(const Duration(seconds: 4));
  expect(fixture.auth.libraryReady, isFalse);
  expect(requests.where((r) => r.url.path.endsWith('/watchlists')),
      hasLength(paged ? 2 : 1));
  expect(requests.where((r) => r.url.path.endsWith('/watchlist-opportunities')),
      isEmpty);
  fixture.releaseLibrary();
  await tester.pump();
  await tester.pump();
  expect(await libraryLoading, isTrue);
  expect(fixture.auth.libraryReady, isTrue);
  expect(tester.takeException(), isNull);
  debugPrint(jsonEncode({
    'savedTitlesReadyAt': readyAt.toIso8601String(),
    'savedTitlesBodyReadyAfterMs': bodyReadyAfterMs,
    'unrelatedLibraryHeldMs': 4000,
    'openingFullListAvailabilityRequests': 0
  }));
  await tester.pumpWidget(const SizedBox.shrink());
}

void main() {
  testWidgets('Watchlist opens only after the final saved page arrives',
      (tester) async {
    await watchlistOpeningJourney(tester, paged: true);
  });
  for (final size in [
    const Size(390, 844),
    const Size(320, 568),
    const Size(820, 1180)
  ]) {
    testWidgets('saved titles appear before the held full library at $size',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await watchlistOpeningJourney(tester,
          textScale: size.width == 320 ? 2 : 1);
    });
  }
}
