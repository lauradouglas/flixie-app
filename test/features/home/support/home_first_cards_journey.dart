import 'dart:async';
import 'dart:convert';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';
import 'package:flixie_app/features/home/data/trending_service.dart';
import 'package:flixie_app/features/home/data/recommendation_service.dart';
import 'package:flixie_app/features/home/presentation/pages/home_screen.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import '../../../home_startup_recovery_test.dart' show Session;
import '../../../auth_recovery_test.dart' show libraryProfile;
import '../continue_watching_summary_test.dart' show quickShow;

/// Real Home and HTTP services, fictional accounts; every request stays local.
Future<void> homeFirstCardsJourney(WidgetTester tester,
    {double textScale = 1}) async {
  SharedPreferences.setMockInitialValues({});
  MovieCacheService().clearCache();
  TrendingService.clearSessionCacheForTesting();
  RecommendationService.invalidateCache();
  HomeScreen.clearSessionSnapshotForTesting();
  final session = Session();
  final auth = AuthProvider(session, MovieService(),
      prefetchAfterAuth: false,
      profileLoader: (id) async => libraryProfile(id),
      termsStatusLoader: () async => true);
  final plans = WatchRequestCache();
  final fullProgress = Completer<http.Response>();
  final details = Completer<http.Response>();
  final requests = <Uri>[];
  http.Response json(Object? data) => http.Response(jsonEncode(data), 200,
      headers: {'content-type': 'application/json'});
  final first = {...quickShow.toJson(), 'name': 'Alien: Earth'};
  final second = {...quickShow.toJson(), 'showId': 17, 'name': 'Spider-Man'};
  final cards = [
    {
      'id': 348,
      'name': 'Alien',
      'mediaType': 'MOVIE',
      'overview': 'Space horror'
    },
    {'id': 559, 'name': 'Spider-Man', 'mediaType': 'MOVIE'},
  ];
  final client = MockClient((request) async {
    requests.add(request.url);
    if (request.method != 'GET') throw StateError('Fixture forbids writes');
    if (request.url.path == '/trending/movie/day') {
      return request.url.queryParameters['summary'] == 'true'
          ? json(cards)
          : await details.future;
    }
    if (request.url.path.endsWith('/shows/continue-watching')) {
      return request.url.queryParameters['limit'] == '1'
          ? json([first])
          : await fullProgress.future;
    }
    if (request.url.path.endsWith('/watchlists')) {
      return json({
        'movieWatchlistWithWatchedStatus': [],
        'showWatchlistWithWatchedStatus': []
      });
    }
    if (request.url.path == '/community/activity') {
      return json({'items': [], 'nextCursor': null});
    }
    if (request.url.path == '/groups/home/watch-plans') {
      return json({'groups': []});
    }
    return json([]);
  });
  ApiClient.useClientForTesting(client);
  try {
    session.events.add(session.identity);
    await tester.pump();
    await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<WatchRequestCache>.value(value: plans),
        ],
        child: MaterialApp(
            theme: AppTheme.darkTheme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(textScale)),
                child: child!),
            home: const HomeScreen())));
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(fullProgress.isCompleted, false);
    expect(details.isCompleted, false);
    expect(find.text('Alien'), findsWidgets);
    final next = find.byKey(const ValueKey('continue-next-15621'));
    expect(next, findsOneWidget);
    expect(tester.widget<FilledButton>(next).onPressed, isNotNull,
        reason:
            'Fresh progress enables Watched before unrelated shows resolve');
    expect(find.byKey(const ValueKey('continue-watching-all')), findsNothing,
        reason: 'A preview cannot advertise a complete list count');
    expect(
        requests
            .where((uri) => uri.path.endsWith('/shows/continue-watching'))
            .map((uri) => uri.queryParameters['limit']),
        ['1', '10']);
    fullProgress.complete(json([first, second]));
    details.complete(json(cards.reversed.toList()));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final all = find.byKey(const ValueKey('continue-watching-all'));
    expect(all, findsOneWidget);
    await tester.ensureVisible(all);
    await tester.tap(all);
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Spider-Man'), findsWidgets);
    expect(tester.takeException(), isNull);
  } finally {
    if (!fullProgress.isCompleted) fullProgress.complete(json([]));
    if (!details.isCompleted) details.complete(json([]));
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    ApiClient.useClientForTesting(null);
    client.close();
    auth.dispose();
    plans.dispose();
    await session.events.close();
  }
}
