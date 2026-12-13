// Patrol's isolated test directory is not recognised by the analyzer as test/.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol_finders/patrol_finders.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/features/movies/presentation/pages/movie_detail_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/group_detail_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/social_screen.dart';
import 'package:flixie_app/features/pick_for_us/pick_for_us_screen.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/watchlist_screen.dart';
import 'package:flixie_app/features/watch_plans/presentation/pages/unified_watch_plans_page.dart';
import '../../test/support/pick_navigation_fixture.dart';

Future<void> pickNavigationJourney(
  PatrolTester $, {
  Future<void> Function(String)? tapNavigation,
  Future<void> Function()? backgroundAndResume,
}) async {
  Future<void> tab(String label) async {
    if (tapNavigation != null) {
      await tapNavigation(label);
    } else {
      await $.tester.tap(find.bySemanticsLabel(label));
    }
    await $.pumpAndSettle();
  }

  SharedPreferences.setMockInitialValues({});
  final fixture = PickNavigationFixture();
  addTearDown(fixture.dispose);
  await fixture.install();
  fixture.router.go('/social');
  await $.pumpWidgetAndSettle(fixture.app());
  await $('Pick together').tap();
  expect(
      $.tester
          .widget<PickForUsScreen>(find.byType(PickForUsScreen))
          .initialCompany,
      'friend');
  await $('Feel good').tap();
  await $('Continue').tap();
  await $.tester.ensureVisible(find.text('Robin'));
  await $('Robin').tap();
  await $('Find our film').tap();
  await $('Alien').waitUntilVisible();
  expect(fixture.picks, 1);
  final friendBody = jsonDecode(fixture.requests
      .lastWhere((r) => r.url.path == '/recommendations/pick-for-us')
      .body) as Map;
  expect(friendBody['friendId'], 'fixture-robin');
  expect(friendBody.containsKey('groupId'), false);
  await $.tester.ensureVisible(find.text('View film details'));
  await $('View film details').tap();
  final filmRoute =
      GoRouterState.of($.tester.element(find.byType(MovieDetailScreen))).uri;
  expect(filmRoute.path, '/movies/348');
  expect(filmRoute.queryParameters['source'], 'pick');
  if (backgroundAndResume != null) await backgroundAndResume();
  fixture.router.pop();
  await $.pumpAndSettle();
  await $('Alien').waitUntilVisible();
  expect(fixture.picks, 1,
      reason: 'returning from details preserves the current pick');
  await $.tester.tap(find.byTooltip('Close picker'));
  await $.pumpAndSettle();
  expect(find.byType(SocialScreen), findsOneWidget);
  await $('See all').tap();
  expect(find.byType(UnifiedWatchPlansPage), findsOneWidget);
  fixture.router.pop();
  await $.pumpAndSettle();

  await tab('Watchlist');
  expect(find.byType(WatchlistScreen), findsOneWidget);
  await $.tester.ensureVisible(find.byType(TextField));
  await $.tester.enterText(find.byType(TextField), 'Alien');
  FocusManager.instance.primaryFocus?.unfocus();
  await $.pumpAndSettle();
  await tab('Search');
  expect(find.text('Trending films'), findsNothing);
  await $.tester.enterText(find.byType(TextField), 'Spider-Man');
  await $.tester.testTextInput.receiveAction(TextInputAction.search);
  FocusManager.instance.primaryFocus?.unfocus();
  await $.pumpAndSettle();
  await tab('Watchlist');
  expect($.tester.widget<TextField>(find.byType(TextField)).controller?.text,
      'Alien');
  await tab('Social');
  await $('Groups').tap();
  await $('Alien fans').tap();
  expect(find.byType(GroupDetailScreen), findsOneWidget);
  await $('Pick together').tap();
  final picker = $.tester.widget<PickForUsScreen>(find.byType(PickForUsScreen));
  expect(picker.initialCompany, 'group');
  expect(picker.initialGroupId, 'fixture-group');
  await $('Continue').tap();
  await $.tester.ensureVisible(find.text('Alien fans'));
  expect(find.text('Alien fans'), findsOneWidget);
  await $('Find our film').tap();
  await $('Alien').waitUntilVisible();
  final groupBody = jsonDecode(fixture.requests
      .lastWhere((r) => r.url.path == '/recommendations/pick-for-us')
      .body) as Map;
  expect(groupBody['groupId'], 'fixture-group');
  expect(groupBody.containsKey('friendId'), false);
  expect(fixture.picks, 2);
  await $.tester.tap(find.byTooltip('Close picker'));
  await $.pumpAndSettle();
  expect(find.byType(GroupDetailScreen), findsOneWidget);
  fixture.router.pop();
  await $.pumpAndSettle();
  await tab('Search');
  expect($.tester.widget<TextField>(find.byType(TextField)).controller?.text,
      'Spider-Man');
  expect(fixture.backend.screens, contains('Pick'));
  expect(
      fixture.backend.events
          .where((e) => e.$1 == 'picker_results_returned')
          .length,
      2);
  expect(
      fixture.backend.events.where((e) => e.$1 == 'picker_choice_made').length,
      1);
  expect($.tester.takeException(), isNull);
  await $.pumpWidgetAndSettle(const SizedBox.shrink());
}
