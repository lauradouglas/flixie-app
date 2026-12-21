import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/movies/presentation/pages/advanced_search_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/search_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../support/api_fixture.dart';
import '../../support/watchlist_auth.dart';
import 'support/advanced_search_fixture.dart';

class _Auth extends TestAuth {
  @override
  int get unreadNotificationCount => 0;
}

Future<GoRouter> openSearch(WidgetTester tester, AdvancedSearchFixture fixture,
    {Size size = const Size(390, 844),
    double scale = 1,
    bool light = false,
    bool advanced = false,
    bool resize = true}) async {
  SharedPreferences.setMockInitialValues({});
  useApiFixture(fixture.client);
  if (resize) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }
  final auth = _Auth();
  addTearDown(auth.dispose);
  final router = GoRouter(
      initialLocation: advanced ? '/search/advanced' : '/search',
      routes: [
        GoRoute(path: '/search', builder: (_, __) => const SearchScreen()),
        GoRoute(
            path: '/search/advanced',
            builder: (_, __) => const AdvancedSearchScreen()),
        for (final kind in ['movies', 'shows'])
          GoRoute(
              path: '/$kind/:id',
              builder: (_, state) => Scaffold(
                  appBar: AppBar(), body: Text('Opened ${state.uri.path}'))),
      ]);
  addTearDown(router.dispose);
  await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
      value: auth,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
        routerConfig: router,
        builder: (context, child) => ColoredBox(
          color: context.colors.background,
          child: MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
        ),
      )));
  await tester.pumpAndSettle();
  return router;
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> pick(
    WidgetTester tester, bool first, String query, String name) async {
  await tapVisible(tester,
      find.byKey(ValueKey('advanced-${first ? 'first' : 'second'}-person')));
  await tester.enterText(
      find.byKey(const ValueKey('advanced-person-query')), query);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
  await tapVisible(tester, find.text(name).last);
}

void main() {
  testWidgets(
      'person picker remains scrollable above a keyboard at doubled text',
      (tester) async {
    await openSearch(tester, AdvancedSearchFixture(),
        size: const Size(320, 568), scale: 2, advanced: true);
    await tapVisible(
        tester, find.byKey(const ValueKey('advanced-first-person')));
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const ValueKey('advanced-person-query')), 'Robert');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Robert Pattinson'));
    expect(find.text('Robert Pattinson'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('small Search toolbar keeps Advanced reachable at doubled text',
      (tester) async {
    await openSearch(tester, AdvancedSearchFixture(),
        size: const Size(320, 568), scale: 2);
    expect(find.byTooltip('Advanced search'), findsOneWidget);
    await tester.tap(find.byTooltip('Advanced search'));
    await tester.pumpAndSettle();
    expect(find.byType(AdvancedSearchScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('advanced catalogue discovery remains public', () {
    expect(GuestAccess.isPublicPath('/search/advanced'), isTrue);
  });

  testWidgets(
      'Search -> pick distinct people -> films/TV -> detail -> retained search',
      (tester) async {
    final fixture = AdvancedSearchFixture();
    await openSearch(tester, fixture);
    expect(fixture.requests, isEmpty);
    await tester.enterText(find.byType(TextField), 'Alien');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Advanced'));
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    await pick(tester, true, 'Robert', 'Robert Pattinson');
    await tapVisible(
        tester, find.byKey(const ValueKey('advanced-second-person')));
    await tester.enterText(
        find.byKey(const ValueKey('advanced-person-query')), 'Robert');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(
        find.text('No other people found. Try another name.'), findsOneWidget);
    await tester.enterText(
        find.byKey(const ValueKey('advanced-person-query')), 'Nolan');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Christopher Nolan').last);
    expect(find.text('Directing'), findsOneWidget,
        reason: 'The people search API supplies known_for_department.');
    await tapVisible(tester, find.text('Find shared titles'));
    expect(find.text('The Odyssey'), findsOneWidget);
    expect(find.text('3 shared titles'), findsOneWidget);
    expect(find.text('Only this person’s film'), findsNothing);
    await tapVisible(tester, find.text('Shows'));
    expect(find.text('Local TV collaboration'), findsOneWidget);
    expect(find.text('The Odyssey'), findsNothing);
    await tapVisible(tester, find.text('Local TV collaboration'));
    expect(find.text('Opened /shows/1'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1 shared show'), findsOneWidget);
    await tapVisible(tester, find.text('Films'));
    await tapVisible(tester, find.text('The Odyssey'));
    expect(find.text('Opened /movies/2'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await pick(tester, false, 'Casey', 'Casey Runtime');
    expect(find.text('Alien'), findsOneWidget);
    expect(find.text('The Odyssey'), findsNothing);
    await tapVisible(tester, find.text('Shows'));
    expect(find.text('No shared TV shows found'), findsOneWidget);
    await tapVisible(tester, find.text('Show all shared titles'));
    expect(find.text('Alien'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Alien');
    expect(tester.takeException(), isNull);
    expect(fixture.requests.every((r) => r.method == 'GET'), isTrue);
  });

  testWidgets(
      'example resolves real search results; credit failure is retryable',
      (tester) async {
    final fixture = AdvancedSearchFixture()..failCredits = true;
    await openSearch(tester, fixture, advanced: true);
    await tapVisible(
        tester, find.text('Robert Pattinson\n+ Christopher Nolan'));
    expect(find.text('Robert Pattinson'), findsOneWidget);
    await tapVisible(tester, find.text('Find shared titles'));
    expect(find.text('Couldn’t load shared titles.'), findsOneWidget);
    expect(find.text('No shared titles found'), findsNothing);
    fixture.failCredits = false;
    await tapVisible(tester, find.text('Try again'));
    expect(find.text('The Odyssey'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'picker paginates, recovers failure and preserves chosen people on cancellation',
      (tester) async {
    final fixture = AdvancedSearchFixture()..failPeople = true;
    await openSearch(tester, fixture, advanced: true);
    await tapVisible(
        tester, find.byKey(const ValueKey('advanced-first-person')));
    await tester.enterText(
        find.byKey(const ValueKey('advanced-person-query')), 'Page');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t search people.'), findsOneWidget);
    fixture.failPeople = false;
    await tapVisible(tester, find.text('Try again'));
    await tapVisible(tester, find.text('Load more people'));
    expect(find.text('Robert Pattinson'), findsOneWidget);
    expect(find.text('Christopher Nolan'), findsOneWidget);
    await tapVisible(tester, find.text('Robert Pattinson'));
    await tapVisible(
        tester, find.byKey(const ValueKey('advanced-second-person')));
    await tapVisible(tester, find.byTooltip('Close person picker'));
    expect(find.text('Robert Pattinson'), findsOneWidget);
    expect(find.text('Choose second person'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (size, scale, light) in [
    (const Size(320, 568), 2.0, false),
    (const Size(844, 390), 2.0, true),
    (const Size(430, 932), 1.0, false),
    (const Size(834, 1194), 2.0, true),
  ]) {
    testWidgets('form, keyboard sheet and results reflow at $size scale $scale',
        (tester) async {
      final fixture = AdvancedSearchFixture();
      await openSearch(tester, fixture,
          size: size, scale: scale, light: light, advanced: true);
      await pick(tester, true, 'Robert', 'Robert Pattinson');
      await pick(tester, false, 'Nolan', 'Christopher Nolan');
      await tapVisible(tester, find.text('Find shared titles'));
      await tapVisible(tester, find.text('Shows'));
      await tester.ensureVisible(find.text('Local TV collaboration'));
      await tester.pumpAndSettle();
      expect(find.text('Local TV collaboration'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
