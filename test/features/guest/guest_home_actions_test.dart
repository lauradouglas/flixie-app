import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/guest/presentation/guest_home_screen.dart';
import 'package:flixie_app/features/watchlist/data/guest_watchlist_store.dart';
import 'package:flixie_app/features/authentication/data/setup_service.dart';
import '../../support/api_fixture.dart';
import 'guest_router_test.dart' show GuestAuth;

void main() {
  final requests = <Uri>[];
  var failOffers = false;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GuestAccess.clear();
    MovieCacheService().clearCache();
    requests.clear();
    failOffers = false;
  });

  Future<GoRouter> home(WidgetTester tester, {double scale = 1}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize =
        scale > 1 ? const Size(320, 568) : const Size(430, 932);
    tester.binding.platformDispatcher.localeTestValue =
        const Locale('en', 'GB');
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
    useApiFixture(MockClient((request) async {
      requests.add(request.url);
      expect(request.method, 'GET');
      const prime = {'provider_id': 1, 'provider_name': 'Prime Video'};
      final data = switch (request.url.path) {
        '/trending/movie/day' => [
            for (final (i, title) in [
              'Alien',
              'Arrival',
              'Interstellar',
              'Past Lives',
              'Spider-Man'
            ].indexed)
              {
                'id': 348 + i,
                'title': title,
                'backdropPath': '/landscape-$i.jpg',
                'mediaType': 'MOVIE',
                'overview': 'A crew encounters an alien aboard their ship.',
                'releaseDate': 'Fri May 25 1979'
              },
          ],
        '/movies/now_playing' => [
            for (final (i, title) in [
              'The Odyssey',
              'Dune',
              'Obsession',
              'Hoppers',
              'Toy Story'
            ].indexed)
              {'id': 1 + i, 'title': title, 'mediaType': 'MOVIE'},
          ],
        '/movies/348/GB/watch/providers' => failOffers
            ? {}
            : {
                'rent': [prime],
                'buy': [prime]
              },
        '/movies/348/watch-providers' => {},
        '/movies/349/GB/watch/providers' => [],
        _ => throw StateError('Unexpected guest request ${request.url}'),
      };
      return http.Response(jsonEncode(data), 200);
    }));
    final auth = GuestAuth();
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __) => const GuestHomeScreen()),
      for (final path in ['/guest-watchlist', '/movies/:id', '/search'])
        GoRoute(
            path: path,
            builder: (_, state) =>
                Scaffold(appBar: AppBar(), body: Text(state.uri.toString()))),
    ]);
    addTearDown(auth.dispose);
    addTearDown(router.dispose);
    await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp.router(
            routerConfig: router,
            theme: AppTheme.darkTheme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!))));
    await tester.pumpAndSettle();
    return router;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await Scrollable.ensureVisible(tester.element(finder), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets(
      'Home saves locally, undoes removal and opens the guest watchlist',
      (tester) async {
    final store = GuestWatchlistStore.instance;
    await store
        .toggle(const SetupTitle(348, 'Alien: Earth', null, isShow: true));
    final router = await home(tester);
    expect(find.text('1979  ·  Film'), findsOneWidget);
    expect(find.text('Your watchlist · 1'), findsOneWidget);
    await tap(tester, find.text('Watchlist'));
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Alien saved'), findsOneWidget);
    expect(find.text('Your watchlist · 2'), findsOneWidget);
    expect(store.homeKeys, {-348, 348});
    await tap(tester, find.text('Saved'));
    expect(store.homeKeys, {-348});
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.homeKeys, {-348, 348});
    await tester.tap(find.text('View list'));
    await tester.pumpAndSettle();
    expect(find.text('/guest-watchlist'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    await tap(tester, find.text('Your watchlist · 2'));
    expect(find.text('/guest-watchlist'), findsOneWidget);
    expect(GuestAccess.awaitingAccount, isFalse);
    expect(requests, hasLength(2));
  });

  testWidgets(
      'See all reaches later films, updates saved state and opens details',
      (tester) async {
    final router = await home(tester);
    expect(find.text('Spider-Man'), findsNothing);
    expect(find.text('Toy Story'), findsNothing);
    await tap(tester, find.text('See all').first);
    await tap(tester, find.byTooltip('Save Spider-Man'));
    expect(find.byTooltip('Remove Spider-Man from watchlist'), findsOneWidget);
    await tap(tester, find.text('Spider-Man'));
    expect(find.text('/movies/352'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    await tap(tester, find.text('See all').last);
    await tap(tester, find.text('Toy Story'));
    expect(find.text('/movies/5'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    await tap(tester, find.text('Search films and shows'));
    expect(find.text('/search?focus=1'), findsOneWidget);
  });

  testWidgets(
      'viewing options load on demand for the cinema region, retry and save at large text',
      (tester) async {
    await home(tester, scale: 2);
    expect(requests.map((r) => r.path),
        unorderedEquals(['/trending/movie/day', '/movies/now_playing']));
    expect(
        requests
            .singleWhere((r) => r.path == '/movies/now_playing')
            .queryParameters['region'],
        'GB');
    failOffers = true;
    await tap(tester, find.text('Where to watch').first);
    expect(requests.last.path, '/movies/348/watch-providers');
    failOffers = false;
    await tap(tester, find.text('Couldn’t load viewing options. Retry'));
    expect(requests.last.path, '/movies/348/GB/watch/providers');
    expect(find.text('Prime Video'), findsOneWidget);
    expect(find.text('Rent or buy'), findsOneWidget);
    expect(find.text('UK listings by JustWatch'), findsOneWidget);
    await tap(
        tester,
        find.descendant(
            of: find.byType(BottomSheet), matching: find.text('Watchlist')));
    expect(find.byType(BottomSheet), findsNothing);
    expect(GuestWatchlistStore.instance.homeKeys, {348});
  });

  testWidgets('selecting another featured film changes the availability lookup',
      (tester) async {
    await home(tester);
    Finder backdrop(int i) => find.byWidgetPredicate((w) =>
        w is CachedNetworkImage &&
        w.imageUrl.endsWith('/w780/landscape-$i.jpg') &&
        w.fit == BoxFit.cover);
    expect(backdrop(0), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Show Arrival, 2 of 4'));
    expect(backdrop(1), findsOneWidget);
    expect(find.text('No. 2 today'), findsOneWidget);
    expect(find.text('Arrival'), findsOneWidget);
    await tap(tester, find.text('Where to watch').last);
    expect(find.text('No viewing options listed for UK yet.'), findsOneWidget);
    expect(requests.last.path, '/movies/349/GB/watch/providers');
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    requests.clear();
    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pumpAndSettle();
    expect(requests.map((uri) => uri.path),
        unorderedEquals(['/trending/movie/day', '/movies/now_playing']));
    expect(find.text('Alien').hitTestable(), findsOneWidget);
    expect(backdrop(0), findsOneWidget);
    expect(find.text('No. 1 today'), findsOneWidget);
  });
}
