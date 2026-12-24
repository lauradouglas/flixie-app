import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/features/guest/presentation/guest_home_screen.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/watchlist/data/guest_watchlist_store.dart';
import 'package:flixie_app/features/authentication/data/setup_service.dart';
import 'package:flixie_app/features/home/data/home_data_service.dart';
import '../../support/api_fixture.dart';

void main() {
  testWidgets(
      'header signup preserves a local pick and Home requests film trending',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final paths = <String>[];
    useApiFixture(MockClient((r) async {
      paths.add(r.url.path);
      return http.Response(
          jsonEncode(r.url.path == '/guest/home'
              ? {'communities': []}
              : r.url.path.startsWith('/trending/')
                  ? [
                      {'id': 348, 'title': 'Alien', 'mediaType': 'MOVIE'},
                      {'id': 1396, 'name': 'Breaking Bad', 'mediaType': 'SHOW'}
                    ]
                  : []),
          200);
    }));
    await GuestWatchlistStore.instance
        .toggle(const SetupTitle(348, 'Alien', null));
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __) => const GuestHomeScreen()),
      GoRoute(
          path: '/auth/signup',
          builder: (_, __) => const Scaffold(body: Text('Account setup'))),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('Join free').hitTestable(), findsOneWidget);
    expect(find.text('Sign in').hitTestable(), findsOneWidget);
    expect(find.text('Your watchlist · 1 pick'), findsOneWidget);
    expect(find.text('Saved on this device'), findsOneWidget);
    expect(paths, contains('/trending/movie/day'));
    expect(
        paths.any((p) =>
            p.contains('/trending/all/') || p.contains('/trending/show/')),
        isFalse);
    await tester.tap(find.text('Join free'));
    await tester.pumpAndSettle();
    expect(find.text('Account setup'), findsOneWidget);
    expect(GuestAccess.action, 'guest-watchlist');
    expect(await GuestWatchlistStore.instance.read(), hasLength(1));
    GuestAccess.clear();
    paths.clear();
    final page = await const HomeDataService().trending('guest', refresh: true);
    expect(page.detailsPending, isFalse);
    final films = page.movies;
    expect(films.map((film) => film.id), [348]);
    expect(films.any((film) => film.isShow), isFalse);
    expect(paths, ['/trending/movie/day']);
  });
  testWidgets(
      'guest Home scrolls past tall sections and header signin replaces stale intent',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    GuestAccess.clear();
    addTearDown(GuestAccess.clear);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    useApiFixture(MockClient((r) async => http.Response(
        jsonEncode(r.url.path == '/guest/home' ? {'communities': []} : []),
        200)));
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __) => const GuestHomeScreen()),
      GoRoute(
          path: '/auth/login',
          builder: (_, __) => const Scaffold(body: Text('Signin destination'))),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    final scroll = find.byKey(const PageStorageKey('guest-home-scroll'));
    final position = tester
        .state<ScrollableState>(find
            .descendant(of: scroll, matching: find.byType(Scrollable))
            .first)
        .position;
    for (var i = 0; i < 12; i++) {
      final before = position.pixels;
      await tester.drag(scroll, const Offset(0, -350));
      await tester.pumpAndSettle();
      expect(position.pixels, greaterThanOrEqualTo(before));
    }
    expect(position.pixels, greaterThan(1500));
    expect(find.text('A little more Flixie').hitTestable(), findsOneWidget);
    for (var i = 0; i < 18 && position.pixels > 0; i++) {
      final before = position.pixels;
      await tester.drag(scroll, const Offset(0, 450));
      await tester.pumpAndSettle();
      expect(position.pixels, lessThanOrEqualTo(before));
    }
    expect(position.pixels, 0);
    GuestAccess.destination = '/flixie-lists/stale-christmas';
    GuestAccess.action = 'curated-list';
    GuestAccess.awaitingAccount = true;
    await tester.tap(find.text('Sign in').first);
    await tester.pumpAndSettle();
    expect(find.text('Signin destination'), findsOneWidget);
    expect(GuestAccess.destination, '/');
    expect(GuestAccess.action, 'home');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
