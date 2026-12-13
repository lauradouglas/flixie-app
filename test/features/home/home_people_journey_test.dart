import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_friends_section.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'support/home_activity_fixture.dart';
import 'support/home_people_activity_journey.dart';

void main() {
  testWidgets('Home list and plan actions reach their existing destinations',
      (t) async {
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (_, __) => Scaffold(
              body: SingleChildScrollView(
                  child: HomeFriendsSection(
                      userId: 'viewer',
                      load: (_) async => [
                            activityFixture(ActivityListType.movieListAdded),
                            activityFixture(ActivityListType.watchRequestSent),
                          ])))),
      GoRoute(
          path: '/movie-lists/:id',
          builder: (_, state) => Scaffold(
              body: Text(
                  'List ${state.pathParameters['id']} owned by ${state.uri.queryParameters['owner']}'))),
      GoRoute(
          path: '/plans',
          builder: (_, __) => const Scaffold(body: Text('Your Watch Plans'))),
    ]);
    addTearDown(router.dispose);
    await t.pumpWidget(MaterialApp.router(routerConfig: router));
    await t.pumpAndSettle();
    await t.tap(find.text('Open list'));
    await t.pumpAndSettle();
    expect(find.text('List fictional-list owned by fictional-robin'),
        findsOneWidget);
    router.pop();
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('View plan'));
    await t.tap(find.text('View plan'));
    await t.pumpAndSettle();
    expect(find.text('Your Watch Plans'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('Home review opens safely and person header opens the profile',
      runHomePeopleActivityJourney);
}
