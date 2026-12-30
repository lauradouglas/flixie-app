import 'watchlist_controls.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/watchlist_screen.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watchlist_movie_row.dart';
import 'api_fixture.dart';
import 'watchlist_auth.dart';

class OpportunityAuth extends TestAuth {
  @override
  Set<int> get cachedUserWatchProviderIds => {337};
}

Future<void> watchlistOpportunityJourney(WidgetTester tester) async {
  final auth = OpportunityAuth()..ids = [1, 2, 3];
  final opportunityRequests = <http.Request>[];
  final unexpectedPaths = <String>[];
  final client = MockClient((request) async {
    Object data;
    if (request.url.path == '/users/me/watchlist-opportunities') {
      // Native frame callbacks can overlap guarded pump operations.
      // Record here; matcher assertions belong in the test body below.
      opportunityRequests.add(request);
      data = {
        'region': 'GB',
        'servicesConfigured': true,
        'items': [
          {
            'movieId': 1,
            'onServices': true,
            'providers': ['Disney+'],
            'recentProviders': ['Disney+'],
            'cinemaDate': null,
            'cinemaChecked': true
          },
          {
            'movieId': 2,
            'onServices': true,
            'providers': ['Netflix'],
            'recentProviders': [],
            'cinemaDate': '2026-11-01',
            'cinemaChecked': true
          },
          {
            'movieId': 3,
            'onServices': false,
            'providers': [],
            'recentProviders': [],
            'cinemaDate': null,
            'cinemaChecked': true
          },
        ]
      };
    } else if (request.url.path == '/movies/friend-recommendations') {
      final ids = (jsonDecode(request.body)['movieIds'] as List).cast<int>();
      data = {
        'items': [
          for (final id in ids)
            {
              'movieId': '$id',
              'recommendPercent': 0,
              'friendCount': 0,
              'recommendedCount': 0,
              'friends': []
            }
        ]
      };
    } else {
      if (request.url.path != '/users/viewer/watch-providers') {
        unexpectedPaths.add(request.url.path);
      }
      data = {'watchProviders': []};
    }
    return http.Response(jsonEncode(data), 200,
        headers: {'content-type': 'application/json'});
  });
  useApiFixture(client);
  await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
      value: auth,
      child: MaterialApp(
          theme: AppTheme.darkTheme, home: const WatchlistScreen())));
  await tester.pumpAndSettle();
  final scrollable = find
      .descendant(
          of: find.byKey(const ValueKey('watchlist-cards')),
          matching: find.byType(Scrollable))
      .first;
  Future<void> choose(String text) async {
    // Avoid a synthetic 3,000px overscroll on iOS's bouncing list physics.
    // This journey tests shortcut selection, not scrolling inertia.
    tester.state<ScrollableState>(scrollable).position.jumpTo(0);
    await tester.pumpAndSettle();
    await openWatchlistFilters(tester);
    // Live native frames can settle before the background check publishes its final count.
    for (var attempt = 0;
        attempt < 100 && find.text(text).evaluate().isEmpty;
        attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text(text), findsOneWidget,
        reason: 'Wait for the completed shortcut count before tapping.');
    await chooseWatchlistFilter(tester, text);
    await applyWatchlistFilters(tester);
  }

  Future<void> results(List<int> ids) async {
    for (final id in ids) {
      final row = find.byWidgetPredicate((widget) =>
          widget is WatchlistMovieRow && widget.watchlistItem.movieId == id);
      await tester.scrollUntilVisible(row, 250,
          scrollable: scrollable, maxScrolls: 30);
      await tester.pumpAndSettle();
      expect(row, findsOneWidget);
    }
    final rows = tester
        .widgetList<WatchlistMovieRow>(find.byType(WatchlistMovieRow))
        .map((r) => r.watchlistItem.movieId)
        .toList();
    expect(rows.every(ids.contains), isTrue);
  }

  expect(opportunityRequests, isEmpty,
      reason: 'Opening must not scan the full saved list');
  expect(find.text('Some updates couldn’t load · Retry'), findsNothing);
  await choose('New on your services');
  expect(find.text('New on your services · 1'), findsOneWidget);
  await results([1]);
  expect(find.text('New on Disney+'), findsOneWidget);
  await choose('New cinema releases · 1');
  await results([2]);
  await choose('On your services · 2');
  await results([1, 2]);
  await choose('All saved titles');
  await tester.scrollUntilVisible(find.text('Film 3'), 250,
      scrollable: scrollable, maxScrolls: 20);
  expect(find.text('Film 3'), findsOneWidget);
  expect(auth.dbUser.movieWatchlist!.length, 3);
  expect(opportunityRequests, isNotEmpty);
  for (final request in opportunityRequests) {
    expect(request.method, 'POST');
    expect(jsonDecode(request.body), {
      'movieIds': [1, 2, 3]
    });
  }
  expect(unexpectedPaths, isEmpty);
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox());
  auth.dispose();
}
