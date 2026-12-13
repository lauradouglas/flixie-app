import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/discovery/presentation/pages/first_open_intro_screen.dart';
import 'package:flixie_app/features/guest/data/first_open_store.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'support/discovery_fixture.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GuestAccess.clear();
  });
  testWidgets(
      'fresh normal launch shows benefits once; browsing remains available afterwards',
      (tester) async {
    final fixture = DiscoveryFixture()..install();
    await tester.pumpWidget(fixture.app());
    await tester.pumpAndSettle();
    expect(find.byType(FirstOpenIntroScreen), findsOneWidget);
    expect(find.text('Welcome to Flixie'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Welcome to Flixie')).dy,
        lessThan(tester.getTopLeft(find.text('What shall\nwe watch?')).dy));
    expect(fixture.requests, isEmpty,
        reason: 'intro does not fetch private or catalogue data');
    await tester.tap(find.text('Keep exploring'));
    await tester.pumpAndSettle();
    expect(find.byType(FirstOpenIntroScreen), findsNothing);
    expect(
        (await SharedPreferences.getInstance())
            .getBool(FirstOpenStore.welcomeSeenKey),
        true);
    await tester.pumpWidget(const SizedBox());
    fixture.dispose();
    final next = DiscoveryFixture()..install();
    addTearDown(next.dispose);
    await tester.pumpWidget(next.app());
    await tester.pumpAndSettle();
    expect(find.byType(FirstOpenIntroScreen), findsNothing);
  });
  testWidgets('a direct destination bypasses the first-open introduction',
      (tester) async {
    final fixture = DiscoveryFixture()..install();
    addTearDown(fixture.dispose);
    fixture.router.go('/explore-flixie?topic=tv');
    await tester.pumpWidget(fixture.app());
    await tester.pumpAndSettle();
    expect(find.text('Pick up where you left off'), findsOneWidget);
    expect(find.byType(FirstOpenIntroScreen), findsNothing);
  });
  testWidgets('Little stories examples retain choices without account writes',
      (tester) async {
    final fixture = DiscoveryFixture()..install();
    addTearDown(fixture.dispose);
    await tester.pumpWidget(fixture.app());
    await tester.pumpAndSettle();
    expect(find.text('What shall\nwe watch?'), findsOneWidget);
    expect(find.text('Dougasaur recommends this'), findsOneWidget);
    await tester.tap(find.text('Just me'));
    await tester.pumpAndSettle();
    expect(find.text('A pick for you'), findsOneWidget);
    expect(find.text('Dougasaur recommends this'), findsNothing);
    await tester.tap(find.text('Try another mood'));
    await tester.pumpAndSettle();
    expect(find.text('Past Lives'), findsOneWidget);
    expect(find.text('A little feeling.'), findsOneWidget);
    await tester.tap(find.byTooltip('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('TV shows'));
    await tester.pumpAndSettle();
    expect(find.text('Severance'), findsOneWidget);
    await tester.tap(find.byTooltip('Slide 1: Pick for Us'));
    await tester.pumpAndSettle();
    expect(find.text('Past Lives'), findsOneWidget);
    expect(find.text('A pick for you'), findsOneWidget);
    await tester.tap(find.byTooltip('Slide 2: Watchlist and services'));
    await tester.pumpAndSettle();
    expect(find.text('Severance'), findsOneWidget);
    await tester.tap(find.text('Films'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Interstellar poster'), findsOneWidget);
    expect(find.bySemanticsLabel('Hoppers poster'), findsOneWidget);
    expect(fixture.requests, isEmpty);
    expect(GuestAccess.awaitingAccount, isFalse);
    expect(tester.takeException(), isNull);
  });
  testWidgets('account creation stays primary throughout all four benefits',
      (tester) async {
    final fixture = DiscoveryFixture()..install();
    addTearDown(fixture.dispose);
    await tester.pumpWidget(fixture.app());
    await tester.pumpAndSettle();
    for (final heading in [
      'What shall\nwe watch?',
      'Your next watches.\nAll together.',
      'Your picks.\nGetting smarter.',
      'Find your\nfilm people.',
    ]) {
      expect(find.text(heading), findsOneWidget);
      expect(find.text('Welcome to Flixie'),
          heading == 'What shall\nwe watch?' ? findsOneWidget : findsNothing);
      expect(
          find.widgetWithText(FilledButton, 'Create account'), findsOneWidget);
      expect(find.text('Keep exploring'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      if (heading != 'Find your\nfilm people.') {
        await tester.tap(find.byTooltip('Next'));
        await tester.pumpAndSettle();
      }
    }
    expect(find.text('Comfort watches'), findsOneWidget);
    expect(fixture.requests, isEmpty);
  });
  testWidgets('example ratings, recommendations and favourites stay local',
      (tester) async {
    final fixture = DiscoveryFixture()..install();
    addTearDown(fixture.dispose);
    await tester.pumpWidget(fixture.app());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Slide 3: Your picks get smarter'));
    await tester.pumpAndSettle();
    final rating = find.byKey(const ValueKey('first-open-example-rating'));
    final favourite =
        find.byKey(const ValueKey('first-open-example-favourite'));
    final recommendation =
        find.byKey(const ValueKey('first-open-example-recommendation'));
    expect(
        find.text(
            'Rate films, recommend the ones you love and save your favourites. It all helps Flixie learn your taste.'),
        findsOneWidget);
    expect(
        find.text(
            'Favourite actors and directors help shape your next pick too.'),
        findsOneWidget);
    expect(find.text('A film to discover'), findsOneWidget);
    await tester.ensureVisible(recommendation);
    await tester.tap(recommendation);
    await tester.pumpAndSettle();
    expect(find.text('Recommending a film helps shape your taste.'),
        findsOneWidget);
    expect(find.text('For your love of thoughtful dramas.'), findsOneWidget);
    expect(
        find.descendant(
            of: recommendation, matching: find.byIcon(Icons.check_rounded)),
        findsOneWidget);
    await tester.tap(recommendation);
    await tester.pumpAndSettle();
    expect(find.text('A film to discover'), findsOneWidget);
    expect(find.text('Something for a thoughtful night.'), findsOneWidget);
    await tester.ensureVisible(rating);
    await tester.tap(rating);
    await tester.pumpAndSettle();
    expect(find.text('A more personal pick'), findsOneWidget);
    expect(find.text('A drama pick for your taste.'), findsOneWidget);
    await tester.tap(favourite);
    await tester.pumpAndSettle();
    expect(find.text('For your love of intimate dramas.'), findsOneWidget);
    await tester.tap(recommendation);
    await tester.pumpAndSettle();
    expect(find.text('For your love of thoughtful dramas.'), findsOneWidget);
    await tester.tap(find.byTooltip('Slide 4: Friends and communities'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Slide 3: Your picks get smarter'));
    await tester.pumpAndSettle();
    expect(find.text('For your love of thoughtful dramas.'), findsOneWidget);
    await tester.ensureVisible(recommendation);
    await tester.tap(recommendation);
    await tester.pumpAndSettle();
    expect(find.text('For your love of intimate dramas.'), findsOneWidget);
    await tester.ensureVisible(rating);
    await tester.tap(rating);
    await tester.pumpAndSettle();
    expect(find.text('For your love of intimate dramas.'), findsOneWidget);
    await tester.tap(favourite);
    await tester.pumpAndSettle();
    expect(find.text('A film to discover'), findsOneWidget);
    expect(find.text('Something for a thoughtful night.'), findsOneWidget);
    expect(fixture.requests, isEmpty);
    expect(GuestAccess.awaitingAccount, isFalse);
    expect((await SharedPreferences.getInstance()).getKeys(),
        {FirstOpenStore.welcomeSeenKey});
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'smarter-picks spelling follows locale changes and preserves choices',
      (tester) async {
    tester.binding.platformDispatcher.localesTestValue = [
      const Locale('en', 'GB')
    ];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    final fixture = DiscoveryFixture()..install();
    addTearDown(fixture.dispose);
    await tester.pumpWidget(fixture.app(locale: null));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Slide 3: Your picks get smarter'));
    await tester.pumpAndSettle();
    expect(
        find.text('Try rating, recommending or favouriting.'), findsOneWidget);
    expect(find.byTooltip('Preview favouriting Aftersun'), findsOneWidget);
    final favourite =
        find.byKey(const ValueKey('first-open-example-favourite'));
    await tester.ensureVisible(favourite);
    await tester.tap(favourite);
    await tester.pumpAndSettle();
    expect(find.text('Your favourites help shape your taste.'), findsOneWidget);

    tester.binding.platformDispatcher.localesTestValue = [
      const Locale('en', 'US')
    ];
    await tester.pumpAndSettle();
    expect(
        find.text(
            'Rate films, recommend the ones you love and save your favorites. It all helps Flixie learn your taste.'),
        findsOneWidget);
    expect(
        find.text(
            'Favorite actors and directors help shape your next pick too.'),
        findsOneWidget);
    expect(find.text('Your favorites help shape your taste.'), findsOneWidget);
    expect(find.byTooltip('Preview favoriting Aftersun'), findsOneWidget);
    expect(find.text('For your love of intimate dramas.'), findsOneWidget);
    await tester.ensureVisible(favourite);
    await tester.tap(favourite);
    await tester.pumpAndSettle();
    expect(
        find.text('Try rating, recommending or favoriting.'), findsOneWidget);

    tester.binding.platformDispatcher.localesTestValue = [
      const Locale('en', 'GB')
    ];
    await tester.pumpAndSettle();
    expect(
        find.text('Try rating, recommending or favouriting.'), findsOneWidget);
    expect(
        find.text(
            'Favourite actors and directors help shape your next pick too.'),
        findsOneWidget);
    expect(find.byTooltip('Preview favouriting Aftersun'), findsOneWidget);
    expect(find.text('A film to discover'), findsOneWidget);
    expect(fixture.requests, isEmpty);
    expect((await SharedPreferences.getInstance()).getKeys(),
        {FirstOpenStore.welcomeSeenKey});
    expect(tester.takeException(), isNull);
  });
  for (final (size, scale) in [
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 2.0),
    (const Size(844, 390), 2.0),
    (const Size(1024, 768), 2.0),
  ]) {
    testWidgets('taste example stays usable on $size / $scale', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fixture = DiscoveryFixture()..install();
      addTearDown(fixture.dispose);
      await tester.pumpWidget(fixture.app(textScale: scale));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Slide 3: Your picks get smarter'));
      await tester.pumpAndSettle();
      final rating = find.byKey(const ValueKey('first-open-example-rating'));
      final favourite =
          find.byKey(const ValueKey('first-open-example-favourite'));
      final recommendation =
          find.byKey(const ValueKey('first-open-example-recommendation'));
      expect(tester.getTopLeft(find.text('Your picks.\nGetting smarter.')).dy,
          lessThan(tester.getTopLeft(rating).dy));
      await tester.ensureVisible(rating);
      await tester.pumpAndSettle();
      await tester.tap(rating);
      await tester.pumpAndSettle();
      await tester.ensureVisible(favourite);
      await tester.pumpAndSettle();
      await tester.tap(favourite);
      await tester.pumpAndSettle();
      expect(find.text('For your love of intimate dramas.'), findsOneWidget);
      await tester.ensureVisible(recommendation);
      await tester.pumpAndSettle();
      await tester.tap(recommendation);
      await tester.pumpAndSettle();
      for (final control in [rating, recommendation, favourite]) {
        expect(tester.getSize(control).width, greaterThanOrEqualTo(44));
        expect(tester.getSize(control).height, greaterThanOrEqualTo(44));
      }
      final reason = find.text('For your love of thoughtful dramas.');
      // At doubled text in landscape, a paragraph can be taller than the
      // viewport. Centre it to check scroll access, rather than requiring its
      // centre to be visible when aligned to the top edge.
      await Scrollable.ensureVisible(tester.element(reason), alignment: .5);
      await tester.pumpAndSettle();
      expect(reason.hitTestable(), findsOneWidget);
      await Scrollable.ensureVisible(tester.element(reason), alignment: 1);
      await tester.pumpAndSettle();
      expect(tester.getBottomRight(reason).dy,
          lessThanOrEqualTo(tester.getBottomRight(find.byType(PageView)).dy));
      expect(find.text('Create account').hitTestable(), findsOneWidget);
      expect(fixture.requests, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }
  for (final choice in ['Create account', 'Sign in', 'Keep exploring']) {
    testWidgets('$choice is available from the first slide', (tester) async {
      final router = GoRouter(initialLocation: '/welcome', routes: [
        GoRoute(
            path: '/welcome', builder: (_, __) => const FirstOpenIntroScreen()),
        for (final path in ['/', '/auth/signup', '/auth/login'])
          GoRoute(
              path: path,
              builder: (_, s) => Scaffold(body: Text('Destination ${s.uri}'))),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.darkTheme, routerConfig: router));
      await tester.pumpAndSettle();
      await tester.tap(find.text(choice));
      await tester.pumpAndSettle();
      expect(find.byType(FirstOpenIntroScreen), findsNothing);
      expect(
          find.textContaining(choice == 'Create account'
              ? '/auth/signup?entry=first_open'
              : choice == 'Sign in'
                  ? '/auth/login'
                  : 'Destination /'),
          findsOneWidget);
    });
  }
  for (final (size, scale) in [
    (const Size(320, 568), 2.0),
    (const Size(844, 390), 2.0),
    (const Size(430, 932), 1.0),
    (const Size(1024, 768), 2.0)
  ]) {
    testWidgets('four slides swipe and remain readable on $size / $scale',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final router = GoRouter(initialLocation: '/welcome', routes: [
        GoRoute(
            path: '/welcome', builder: (_, __) => const FirstOpenIntroScreen())
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(
          theme: AppTheme.darkTheme,
          routerConfig: router,
          builder: (c, child) => MediaQuery(
              data: MediaQuery.of(c)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!)));
      await tester.pumpAndSettle();
      await tester.timedDrag(
          find.byType(PageView),
          Offset(-tester.getSize(find.byType(PageView)).width * .6, 0),
          const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(
          find.byWidgetPredicate(
              (w) => w is Semantics && w.properties.label == 'Slide 2 of 4'),
          findsOneWidget);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byTooltip('Next'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      expect(
          find.byWidgetPredicate(
              (w) => w is Semantics && w.properties.label == 'Slide 4 of 4'),
          findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
      expect(find.text('Keep exploring'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
