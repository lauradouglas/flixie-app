import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_section.dart';
import '../../support/film_guidance_fixture.dart';
import 'support/home_watchlist_fixture.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(844, 390),
    const Size(834, 1194)
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('available picks and routes stay usable at $size/$scale',
          (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final auth = HomeWatchlistFixtureAuth();
        final service = HomeWatchlistFixtureService();
        final router = GoRouter(routes: [
          GoRoute(
              path: '/',
              builder: (_, __) => Scaffold(
                  body: SingleChildScrollView(
                      child: HomeSavedFilmRail(service: service)))),
          GoRoute(
              path: '/movies/:id',
              builder: (_, state) =>
                  Scaffold(body: Text('Film ${state.pathParameters['id']}'))),
          GoRoute(
              path: '/watchlist',
              builder: (_, __) => const Scaffold(body: Text('Full watchlist'))),
        ]);
        addTearDown(router.dispose);
        addTearDown(auth.dispose);
        await t.pumpWidget(
            guidanceApp(auth: auth, router: router, textScale: scale));
        await t.pumpAndSettle();
        final pastLives = find.text('Past Lives');
        expect(t.getTopLeft(pastLives).dx,
            lessThan(t.getTopLeft(find.text('Alien')).dx));
        expect(find.text('On Apple TV'), findsOneWidget);
        expect(find.text('On Netflix'), findsOneWidget);
        expect(find.text('Cinema release'), findsOneWidget);
        expect(find.text('Check showtimes'), findsOneWidget);
        await t.ensureVisible(pastLives);
        await t.tap(pastLives);
        await t.pumpAndSettle();
        expect(find.text('Film 666277'), findsOneWidget);
        router.pop();
        await t.pumpAndSettle();
        // Browse the larger film rail and open its last card as well.
        await t.ensureVisible(find.text('Alien'));
        await t.tap(find.text('Alien'));
        await t.pumpAndSettle();
        expect(find.text('Film 348'), findsOneWidget);
        router.pop();
        await t.pumpAndSettle();
        await t.ensureVisible(find.text('See all'));
        await t.tap(find.text('See all'));
        await t.pumpAndSettle();
        expect(find.text('Full watchlist'), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets(
      'paid-only saves are not Home picks and See all remains available',
      (t) async {
    final auth = HomeWatchlistFixtureAuth();
    final service = HomeWatchlistFixtureService()..paidOnly = true;
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (_, __) => Scaffold(
              body: SingleChildScrollView(
                  child: HomeSavedFilmRail(service: service)))),
      GoRoute(
          path: '/watchlist',
          builder: (_, __) =>
              const Scaffold(body: Text('Full saved collection'))),
    ]);
    addTearDown(router.dispose);
    addTearDown(auth.dispose);
    await t.pumpWidget(guidanceApp(auth: auth, router: router));
    await t.pumpAndSettle();
    expect(find.text('Past Lives'), findsNothing);
    expect(find.text('Alien'), findsNothing);
    expect(
        find.textContaining('We couldn’t confirm any picks'), findsOneWidget);
    await t.tap(find.text('See all'));
    await t.pumpAndSettle();
    expect(find.text('Full saved collection'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'offline checks offer the full list without unqualified film picks',
      (t) async {
    final auth = HomeWatchlistFixtureAuth();
    final service = HomeWatchlistFixtureService()..offline = true;
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (_, __) => Scaffold(
              body: SingleChildScrollView(
                  child: HomeSavedFilmRail(service: service))))
    ]);
    addTearDown(router.dispose);
    addTearDown(auth.dispose);
    await t.pumpWidget(guidanceApp(auth: auth, router: router));
    await t.pumpAndSettle();
    expect(
        find.textContaining('We couldn’t confirm any picks'), findsOneWidget);
    expect(find.text('Past Lives'), findsNothing);
    expect(find.text('On Apple TV'), findsNothing);
    expect(find.text('Cinema release\nCheck showtimes'), findsNothing);
    expect(find.text('See all'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
