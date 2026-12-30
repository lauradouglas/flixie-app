import 'watchlist_opportunity_fixture.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/watchlist_screen.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watch_soon_section.dart';
import 'api_fixture.dart';
import 'watchlist_auth.dart';

Future<void> watchSoonJourney(WidgetTester tester) async {
  final auth = TestAuth()..ids = [348];
  final controller = WatchSoonController()..syncUser('viewer', 0);
  var saved = false, writes = 0;
  final client = MockClient((request) async {
    final opportunity = watchlistOpportunityFixtureResponse(request);
    if (opportunity != null) return opportunity;
    Object data;
    if (request.url.path == '/users/me/watch-soon') {
      data = {
        'items': saved
            ? [
                {
                  'movieId': 348,
                  'movie': {'id': 348, 'title': 'Film 348'}
                }
              ]
            : []
      };
    } else if (request.url.path == '/users/me/watch-soon/348') {
      expect(request.method, 'PUT');
      saved = jsonDecode(request.body)['enabled'] as bool;
      writes++;
      data = {'movieId': 348, 'enabled': saved};
    } else if (request.url.path == '/movies/friend-recommendations') {
      data = {
        'items': [
          {
            'movieId': '348',
            'recommendPercent': 0,
            'friendCount': 0,
            'recommendedCount': 0,
            'friends': []
          }
        ]
      };
    } else {
      expect(request.url.path, '/users/viewer/watch-providers');
      data = {'watchProviders': []};
    }
    return http.Response(jsonEncode(data), 200,
        headers: {'content-type': 'application/json'});
  });
  useApiFixture(client);
  var home = false;
  await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<WatchSoonController>.value(value: controller),
      ],
      child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: StatefulBuilder(
              builder: (context, update) => Scaffold(
                    appBar: AppBar(actions: [
                      TextButton(
                          onPressed: () => update(() => home = !home),
                          child: Text(home ? 'Open Watchlist' : 'Open Home'))
                    ]),
                    body: home
                        ? const SingleChildScrollView(
                            child: WatchSoonSection(home: true))
                        : const WatchlistScreen(),
                  )))));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(find.byTooltip('More actions'), 350,
      scrollable: find
          .descendant(
              of: find.byKey(const ValueKey('watchlist-cards')),
              matching: find.byType(Scrollable))
          .first,
      maxScrolls: 12);
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('More actions'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Watch soon'));
  await tester.pumpAndSettle();
  expect(saved, isTrue);
  expect(controller.contains(348), isTrue);
  await tester.tap(find.text('Open Home'));
  await tester.pumpAndSettle();
  expect(find.text('Watch soon'), findsOneWidget);
  expect(find.text('Film 348'), findsOneWidget);
  await tester.tap(find.byTooltip('Watch soon options for Film 348'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Remove from Watch soon'));
  await tester.pumpAndSettle();
  expect(saved, isFalse);
  expect(find.text('Watch soon'), findsNothing);
  await tester.tap(find.text('Open Watchlist'));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(find.text('Film 348'), 250,
      scrollable: find
          .descendant(
              of: find.byKey(const ValueKey('watchlist-cards')),
              matching: find.byType(Scrollable))
          .first,
      maxScrolls: 15);
  await tester.pumpAndSettle();
  expect(find.text('Film 348'), findsOneWidget);
  await tester.tap(find.byTooltip('More actions'));
  await tester.pumpAndSettle();
  expect(find.text('Watch soon'), findsOneWidget);
  expect(auth.dbUser.movieWatchlist!.single.movieId, 348);
  expect(writes, 2);
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox.shrink());
  controller.dispose();
  auth.dispose();
}
