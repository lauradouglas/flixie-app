import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/features/movies/presentation/pages/title_cast_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/person_detail_screen.dart';
import 'package:flixie_app/features/movies/models/title_cast.dart';
import '../../support/cast_navigation_fixture.dart';

Future<void> castReturnJourney(WidgetTester tester,
    {required bool isShow}) async {
  final fixture = CastNavigationFixture()..install();
  final path = '/${isShow ? 'shows' : 'movies'}/101/cast';
  fixture.router.go(path);
  await tester.pumpWidget(fixture.app());
  await tester.pumpAndSettle();
  expect(find.byType(TitleCastScreen), findsOneWidget);
  expect(find.byType(BottomSheet), findsNothing);
  await tester.enterText(find.byType(TextField), 'explorer');
  await tester.tap(find.byTooltip('Sort cast'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Actor name').last);
  await tester.pumpAndSettle();
  final scrollable = find
      .descendant(
          of: find.byType(TitleCastScreen), matching: find.byType(Scrollable))
      .first;
  final person = find.byKey(const ValueKey('cast-person-20'));
  await tester.scrollUntilVisible(person, 220, scrollable: scrollable);
  await tester.ensureVisible(person);
  await tester.pumpAndSettle();
  final before = tester.state<ScrollableState>(scrollable).position.pixels;
  await tester.tap(person);
  await tester.pumpAndSettle();
  final personRoute =
      GoRouterState.of(tester.element(find.byType(PersonDetailScreen))).uri;
  expect(personRoute.path, '/people/20');
  expect(personRoute.queryParameters['parentContentType'],
      isShow ? 'show' : 'movie');
  expect(find.text('Casey Fixture 20'), findsOneWidget);
  await tester.pageBack();
  await tester.pumpAndSettle();
  expect(fixture.router.routeInformationProvider.value.uri.path, path);
  expect(tester.state<ScrollableState>(scrollable).position.pixels, before);
  await tester.scrollUntilVisible(find.text('Actor name'), -250,
      scrollable: scrollable);
  expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'explorer');
  expect(find.text('Actor name'), findsOneWidget);
  expect(
      fixture.reads.where(
          (path) => path == '/${isShow ? 'shows' : 'movies'}/101/credits'),
      hasLength(1));
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox.shrink());
  fixture.dispose();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final isShow in [false, true]) {
    for (final supportsPreviews in [true, false]) {
      testWidgets(
          '${isShow ? 'TV' : 'film'} detail opens a searchable full cast with preview support $supportsPreviews',
          (tester) async {
        final fixture = CastNavigationFixture()
          ..supportsPreviews = supportsPreviews
          ..install();
        addTearDown(fixture.dispose);
        final path = '/${isShow ? 'shows' : 'movies'}/101';
        fixture.router.go(path);
        await tester.pumpWidget(fixture.app());
        await tester.pumpAndSettle();
        expect(fixture.creditViews, ['detail']);
        final button =
            isShow ? find.text('View all') : find.text('See all').first;
        await tester.scrollUntilVisible(button, 250,
            scrollable: find.byType(Scrollable).first, maxScrolls: 10);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.byType(TitleCastScreen), findsOneWidget);
        expect(find.text(isShow ? 'Alien: Earth' : 'Alien'), findsOneWidget);
        expect(find.text('45 cast members'), findsOneWidget);
        expect(fixture.creditViews,
            ['detail', if (supportsPreviews) isShow ? 'full' : 'legacy']);
        await tester.enterText(find.byType(TextField), 'Fixture 45');
        await tester.pumpAndSettle();
        expect(find.text('Casey Fixture 45'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(fixture.router.routeInformationProvider.value.uri.path, path);
        expect(tester.takeException(), isNull);
      });
    }
    testWidgets(
        'full ${isShow ? 'show' : 'film'} cast returns from a person with search, sort and scroll intact',
        (tester) => castReturnJourney(tester, isShow: isShow));
    testWidgets(
        'opening a ready ${isShow ? 'show' : 'film'} cast reuses its credits and Back returns to its origin',
        (tester) async {
      final fixture = CastNavigationFixture()..install();
      addTearDown(fixture.dispose);
      fixture.router.go('/${isShow ? 'shows' : 'movies'}/101');
      await tester.pumpWidget(fixture.app());
      await tester.pumpAndSettle();
      final creditsReads =
          fixture.reads.where((path) => path.endsWith('/credits')).length;
      // Use the same immutable ready metadata supplied by title entry actions.
      fixture.router.push('/${isShow ? 'shows' : 'movies'}/101/cast',
          extra: TitleCast(title: 'Alien', members: const [
            TitleCastMember(
                id: 42, name: 'Casey Fixture', character: 'The explorer'),
          ]));
      await tester.pumpAndSettle();
      expect(find.text('Casey Fixture'), findsOneWidget);
      expect(fixture.reads.where((path) => path.endsWith('/credits')).length,
          creditsReads);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(TitleCastScreen), findsNothing);
      expect(fixture.router.routeInformationProvider.value.uri.path,
          '/${isShow ? 'shows' : 'movies'}/101');
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('a failed full cast retries without losing the preview title',
      (tester) async {
    final fixture = CastNavigationFixture()
      ..install()
      ..failCast = true;
    addTearDown(fixture.dispose);
    fixture.router
        .go('/movies/101/cast', extra: const TitleCast.preview('Alien'));
    await tester.pumpWidget(fixture.app());
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t load the cast.'), findsOneWidget);
    fixture.failCast = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Alien'), findsOneWidget);
    expect(find.text('45 cast members'), findsOneWidget);
    expect(fixture.creditViews, ['legacy', 'legacy']);
  });
  testWidgets(
      'cast failure can retry and a direct entry has a parent Back route',
      (tester) async {
    final fixture = CastNavigationFixture()
      ..install()
      ..failCast = true;
    addTearDown(fixture.dispose);
    fixture.router.go('/shows/101/cast');
    await tester.pumpWidget(fixture.app());
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t load the cast.'), findsOneWidget);
    fixture.failCast = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('45 cast members'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'no match');
    await tester.pumpAndSettle();
    expect(find.text('No cast members found'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
        fixture.router.routeInformationProvider.value.uri.path, '/shows/101');
  });
  for (final (size, scale) in [
    (const Size(320, 568), 2.0),
    (const Size(844, 390), 1.0),
    (const Size(1024, 768), 1.0),
  ]) {
    testWidgets('cast wraps at $size with text scale $scale', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fixture = CastNavigationFixture()..install();
      addTearDown(fixture.dispose);
      fixture.router.go('/shows/101/cast');
      await tester.pumpWidget(fixture.app(scale: scale, dark: scale == 1));
      await tester.pumpAndSettle();
      final name = tester.widget<Text>(find.text('Casey Fixture 01'));
      expect(name.maxLines, isNull);
      expect(name.overflow, isNull);
      expect(tester.takeException(), isNull);
    });
  }
}
