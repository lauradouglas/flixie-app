import 'package:flixie_app/features/watch_plans/presentation/widgets/home_watch_plans_carousel.dart';
import 'package:flixie_app/app/router/router.dart' show MainNavigationShell;
import 'package:flixie_app/features/movies/presentation/widgets/movie_detail_hero.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../patrol_test/support/store_screenshot_fixture.dart';
import 'support/api_fixture.dart';

void main() {
  testWidgets(
      'portrait tablet Home shows three current plans, their total and the current detail route',
      (tester) async {
    SharedPreferences.setMockInitialValues(
        {'build_taste_v1:store-viewer:hidden': true});
    tester.view.physicalSize = const Size(1032, 1376);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final fixture = StoreScreenshotFixture(planCount: 4);
    useApiFixture(fixture.client);
    final auth = StoreScreenshotAuth();
    final router = storeScreenshotRouter();
    addTearDown(auth.dispose);
    addTearDown(router.dispose);
    await tester.pumpWidget(storeScreenshotApp(auth, router));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('home-tablet-portrait-layout')),
        findsOneWidget);
    final card = find.byType(HomeWatchPlansCarousel);
    expect(card, findsOneWidget);
    expect(tester.getSize(card).height, greaterThan(100));
    await Scrollable.ensureVisible(tester.element(card), alignment: .3);
    await tester.pumpAndSettle();
    expect(find.text('See all (4)'), findsOneWidget);
    for (final id in ['store-movie-night', 'store-movie-night-1', 'store-movie-night-2']) {
      expect(find.byKey(ValueKey('home-watch-plan-unified:$id')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('home-watch-plan-unified:store-movie-night-3')),
        findsNothing);
    final plan = find.descendant(
        of: find.byKey(const ValueKey('home-watch-plan-unified:store-movie-night')),
        matching: find.text('Alien'));
    expect(plan, findsOneWidget);
    // The real Home reveal waits for its bounded artwork warming. Images use
    // the widget test's unavailable network, so advance that deadline first.
    await tester.pump(const Duration(seconds: 16));
    await tester.pumpAndSettle();
    await tester.ensureVisible(plan);
    await tester.pumpAndSettle();
    await tester.tap(plan);
    await tester.pumpAndSettle();
    expect(find.text('People & replies'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Pick for me'), findsOneWidget);
    expect(fixture.unexpectedRequests, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 16));
  });

  testWidgets(
      'all US store destinations use American English through isolated fixtures',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(440, 956);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final fixture = StoreScreenshotFixture(americanEnglish: true);
    useApiFixture(fixture.client);
    final auth = StoreScreenshotAuth(americanEnglish: true);
    final router = storeScreenshotRouter(americanEnglish: true);
    addTearDown(auth.dispose);
    addTearDown(router.dispose);
    await tester.pumpWidget(
        storeScreenshotApp(auth, router, locale: const Locale('en', 'US')));
    for (final (route, label) in [
      ('/', 'Pick for me'),
      ('/profile', 'alexriver'),
      ('/profile/diary', 'Dear film diary,'),
      ('/watchlist', 'Interstellar'),
      ('/plans/store-movie-night', 'Alien'),
      ('/community/spaces/18', 'The shows that stay with you'),
      ('/movies/157336', 'Interstellar'),
      ('/movies/1368337', 'The Odyssey'),
      ('/shows/15621', 'The Newsroom'),
    ]) {
      router.go(route);
      await tester.pumpAndSettle();
      expect(find.textContaining(label), findsWidgets, reason: route);
      expect(
          Localizations.localeOf(
              tester.element(find.textContaining(label).first)),
          const Locale('en', 'US'));
      if (route == '/movies/157336') {
        expect(find.text('Favorite'), findsOneWidget);
        expect(find.text('Favourite'), findsNothing);
        // Both the regional title metadata and viewing options use US.
        expect(find.text('US'), findsNWidgets(2));
        expect(find.text('UK'), findsNothing);
      }
      expect(
          MediaQuery.disableAnimationsOf(
              tester.element(find.textContaining(label).first)),
          isTrue,
          reason: 'Store stills must settle decorative animation loops');
      expect(fixture.unexpectedRequests, isEmpty, reason: route);
      expect(find.textContaining('Couldn’t load'), findsNothing, reason: route);
      expect(find.text('Episode details unavailable'), findsNothing,
          reason: route);
      expect(tester.takeException(), isNull, reason: route);
      expect(
          tester
              .widget<ColoredBox>(
                  find.byKey(const ValueKey('screenshot-app-background')))
              .color,
          FlixieColors.background,
          reason: 'Transparent routes must use the production backdrop');
      if (route == '/profile/diary') {
        expect(find.text('Still thinking about that ending.'), findsOneWidget);
        expect(find.textContaining('Interstellar'), findsWidgets);
        expect(find.textContaining('Alien'), findsWidgets);
      }
      if (route == '/watchlist') {
        expect(find.textContaining('Some updates couldn’t load'), findsNothing);
        expect(find.text('2 friends watched'), findsWidgets);
        expect(find.textContaining('8.5'), findsWidgets);
        expect(find.text('No friends watched yet').hitTestable(), findsNothing);
        expect(find.text('No providers found').hitTestable(), findsNothing);
      }
      if (route == '/plans/store-movie-night') {
        expect(find.text('Plan confirmed'), findsOneWidget);
        expect(find.text('Add to calendar'), findsOneWidget);
      }
      if (route == '/movies/1368337') {
        final hero =
            tester.widget<MovieDetailHero>(find.byType(MovieDetailHero));
        expect(hero.movie.title, 'The Odyssey');
        expect(hero.movie.backdropPath, '/sSIzzVhhLfgLKVBcAUv0X6cLYz9.jpg');
      }
      if (route == '/shows/15621') {
        final synopsis = find.textContaining('cable-news program,');
        await tester.scrollUntilVisible(synopsis, 350,
            scrollable: find
                .descendant(
                    of: find.byType(CustomScrollView).last,
                    matching: find.byType(Scrollable))
                .first);
        await tester.pumpAndSettle();
        expect(synopsis.hitTestable(), findsOneWidget);
        expect(find.textContaining('cable-news programme'), findsNothing);
      }
      if (route == '/movies/157336') {
        expect(find.text('8.7/10'), findsOneWidget);
        expect(find.text('No ratings yet'), findsNothing);
        await Scrollable.ensureVisible(tester.element(find.text('Friends')),
            alignment: 0.08);
        await tester.pumpAndSettle();
        expect(find.text('jamie').hitTestable(), findsOneWidget);
        expect(find.text('morganlee').hitTestable(), findsOneWidget);
        expect(find.text('People you follow').hitTestable(), findsOneWidget);
        expect(find.text('ninawatches').hitTestable(), findsOneWidget);
        expect(find.text('Interstellar deserves the big screen').hitTestable(),
            findsOneWidget);
      }
    }
    router.go('/pick-for-us');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get hooked'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3 hours'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find my film'));
    await tester.pumpAndSettle();
    expect(find.text('Tonight’s pick'), findsOneWidget);
    expect(tester.widget<MainNavigationShell>(find.byType(MainNavigationShell))
        .navigationShell.currentIndex, 2);
    router.go('/movies/157336');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rate & log').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, '9'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Recommend'));
    await tester.pumpAndSettle();
    expect(find.text('Save watch'), findsOneWidget);
    expect(fixture.unexpectedRequests, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    // Drain the production image/palette deadlines under the fake clock.
    await tester.pump(const Duration(seconds: 16));
  });
}
