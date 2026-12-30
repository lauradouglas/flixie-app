import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:flixie_app/features/movies/presentation/pages/watch_history_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/movie_detail_screen.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_history_card.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watchlist_library_switch.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import '../../support/watch_history_navigation_fixture.dart';

final savedView = find.byKey(const ValueKey('watchlist-view-saved'));
final watchedView = find.byKey(const ValueKey('watchlist-view-watched'));
final historySearch = find.byKey(const ValueKey('watch-history-search'));

Finder historyTitle(String text) => find.descendant(
    of: find.byType(WatchHistoryCard), matching: find.text(text));

Future<void> revealHistoryShortcut(WidgetTester tester, Finder shortcut) async {
  // The Taste tab builds the library lazily below the profile header.
  final profile = find.byKey(const PageStorageKey('profile-scroll'));
  for (var step = 0; step < 20 && shortcut.evaluate().isEmpty; step++) {
    await tester.drag(profile, const Offset(0, -180));
    await tester.pumpAndSettle();
  }
  await Scrollable.ensureVisible(tester.element(shortcut), alignment: .5);
  await tester.pumpAndSettle();
  expect(shortcut.hitTestable(), findsOneWidget);
}

Future<void> watchHistoryNavigationJourney(WidgetTester tester,
    {double textScale = 1,
    bool light = false,
    Future<void> Function(String stage)? capture}) async {
  final f = WatchHistoryNavigationFixture();
  await f.install();
  addTearDown(f.dispose);
  f.router.go('/watchlist');
  await tester.pumpWidget(f.app(textScale: textScale, light: light));
  await tester.pumpAndSettle();
  expect(find.byType(WatchlistLibrarySwitch), findsOneWidget,
      reason:
          '${f.router.routeInformationProvider.value.uri} / ${find.byType(Text).evaluate().map((e) => (e.widget as Text).data).toList()}');
  expect(find.byType(AppBar), findsNothing);
  expect(f.historyRequests.where((r) => r.url.path.endsWith('/movies/watched')),
      isEmpty);
  await capture?.call('01-watchlist');
  await tester.tap(watchedView);
  await tester.pumpAndSettle();
  expect(f.router.routeInformationProvider.value.uri.toString(),
      '/watchlist?view=watched');
  expect(find.byType(WatchHistoryScreen), findsOneWidget);
  // Interstellar was watched but is not in the saved Watchlist fixture.
  expect(historyTitle('Interstellar'), findsOneWidget);
  expect(find.text('2 watches'), findsOneWidget);
  await capture?.call('02-watched');
  await tester.enterText(historySearch, 'Interstellar');
  await tester.pumpAndSettle();
  expect(historyTitle('Interstellar'), findsOneWidget);
  expect(find.text('Alien'), findsNothing);
  await tester.tap(savedView);
  await tester.pumpAndSettle();
  await tester.tap(watchedView);
  await tester.pumpAndSettle();
  expect(
      tester.widget<TextField>(historySearch).controller!.text, 'Interstellar');
  await tester.tap(find.byKey(const ValueKey('watch-history-clear-search')));
  await tester.pumpAndSettle();
  expect(tester.widget<TextField>(historySearch).controller!.text, isEmpty);
  final typeControls = find.byType(WatchHistoryScreen);
  final shows = find.descendant(of: typeControls, matching: find.text('Shows'));
  await tester.ensureVisible(shows);
  await tester.tap(shows);
  await tester.pumpAndSettle();
  expect(find.text('Alien: Earth'), findsOneWidget);
  await tester
      .tap(find.descendant(of: typeControls, matching: find.text('Films')));
  await tester.pumpAndSettle();
  final card = find.byType(WatchHistoryCard).first;
  await tester.ensureVisible(card);
  await tester
      .tap(find.descendant(of: card, matching: find.byType(AspectRatio)).first);
  await tester.pumpAndSettle();
  expect(find.byType(MovieDetailScreen), findsOneWidget);
  expect(f.requests.any((request) => request.url.path == '/movies/id/348'),
      isTrue);
  expect(f.router.canPop(), isTrue);
  f.router.pop();
  await tester.pumpAndSettle();
  expect(find.byType(WatchHistoryScreen), findsOneWidget);
  await tester.drag(find.byType(NestedScrollView), const Offset(0, 400));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const ValueKey('watch-history-sort')));
  await tester.tap(find.byKey(const ValueKey('watch-history-sort')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Title Z–A'));
  await tester.pumpAndSettle();
  expect(
      tester
          .widget<WatchHistoryCard>(find.byType(WatchHistoryCard).first)
          .title,
      'Interstellar');
  f.router.go('/profile');
  await tester.pumpAndSettle();
  final shortcut = find.byKey(const ValueKey('profile-watch-history'));
  await revealHistoryShortcut(tester, shortcut);
  await tester.pumpAndSettle();
  await capture?.call('03-profile');
  await tester.tap(shortcut);
  await tester.pumpAndSettle();
  expect(f.router.routeInformationProvider.value.uri.queryParameters['view'],
      'watched');
  expect(find.text('Title Z–A'), findsOneWidget);
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox.shrink());
}

void main() {
  testWidgets('switch opens all history and retains search and title return',
      (tester) => watchHistoryNavigationJourney(tester));

  testWidgets('Profile shortcut selects Watched again after returning to saved',
      (tester) async {
    final f = WatchHistoryNavigationFixture();
    await f.install();
    addTearDown(f.dispose);
    f.router.go('/profile');
    await tester.pumpWidget(f.app());
    await tester.pumpAndSettle();
    final shortcut = find.byKey(const ValueKey('profile-watch-history'));
    expect(shortcut, findsOneWidget);
    final avatar =
        tester.widget<ProfileAvatarView>(find.byType(ProfileAvatarView).first);
    expect(avatar.profileBadges, ['EARLY_ADOPTER']);
    await revealHistoryShortcut(tester, shortcut);
    await tester.tap(shortcut);
    await tester.pumpAndSettle();
    expect(historyTitle('Interstellar'), findsOneWidget);
    await tester.tap(savedView);
    await tester.pumpAndSettle();
    f.router.go('/profile');
    await tester.pumpAndSettle();
    await revealHistoryShortcut(tester, shortcut);
    await tester.tap(shortcut);
    await tester.pumpAndSettle();
    expect(f.router.routeInformationProvider.value.uri.queryParameters['view'],
        'watched');
    expect(historyTitle('Interstellar'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('hidden history refreshes after an activity change',
      (tester) async {
    final f = WatchHistoryNavigationFixture();
    await f.install();
    addTearDown(f.dispose);
    f.router.go('/watchlist?view=watched');
    await tester.pumpWidget(f.app());
    await tester.pumpAndSettle();
    await tester.tap(savedView);
    await tester.pumpAndSettle();
    f.includeObsession = true;
    f.auth.activityVersion++;
    f.auth.notifyOnly();
    await tester.pumpAndSettle();
    await tester.tap(watchedView);
    await tester.pumpAndSettle();
    await tester.enterText(historySearch, 'Obsession');
    await tester.pumpAndSettle();
    expect(historyTitle('Obsession'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('late old-account history cannot appear after switching accounts',
      (tester) async {
    final f = WatchHistoryNavigationFixture();
    await f.install();
    addTearDown(f.dispose);
    final held = Completer<http.Response>();
    f.heldHistory = held;
    f.router.go('/watchlist?view=watched');
    await tester.pumpWidget(f.app());
    await tester.pump(const Duration(milliseconds: 100));
    f.heldHistory = null;
    f.changeAccount();
    await tester.pumpAndSettle();
    held.complete(
        http.Response(jsonEncode([historyFilm(348, 'Alien', 'viewer')]), 200));
    await tester.pumpAndSettle();
    expect(find.text('Spider-Man'), findsOneWidget);
    expect(find.text('Alien'), findsNothing);
    expect(historyTitle('Interstellar'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('history failure retries without a false empty state',
      (tester) async {
    final f = WatchHistoryNavigationFixture()..failHistory = true;
    await f.install();
    addTearDown(f.dispose);
    f.router.go('/watchlist?view=watched');
    await tester.pumpWidget(f.app());
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t load your watch history.'), findsOneWidget);
    expect(find.text('No watch history yet'), findsNothing);
    f.failHistory = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(historyTitle('Interstellar'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final (size, scale, light) in [
    (const Size(320, 568), 2.0, false),
    (const Size(430, 932), 1.0, true),
    (const Size(844, 390), 2.0, false),
    (const Size(1024, 768), 2.0, true),
  ]) {
    testWidgets('history controls and rows wrap at $size / $scale',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final f = WatchHistoryNavigationFixture();
      await f.install();
      addTearDown(f.dispose);
      f.router.go('/watchlist?view=watched');
      await tester.pumpWidget(f.app(textScale: scale, light: light));
      await tester.pumpAndSettle();
      await tester.enterText(historySearch, 'Interstellar');
      await tester.pumpAndSettle();
      if (historyTitle('Interstellar').evaluate().isEmpty) {
        await tester.drag(find.byType(NestedScrollView), const Offset(0, -300));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(historyTitle('Interstellar'));
      expect(historyTitle('Interstellar'), findsOneWidget);
      expect(tester.takeException(), isNull);
      f.router.go('/profile');
      await tester.pumpAndSettle();
      final shortcut = find.byKey(const ValueKey('profile-watch-history'));
      await revealHistoryShortcut(tester, shortcut);
      await tester.pumpAndSettle();
      expect(shortcut.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
