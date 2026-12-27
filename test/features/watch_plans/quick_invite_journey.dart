import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_request_sheet.dart';
import '../../support/unified_plan_fixture.dart';
import 'unified_watch_plans_test.dart' show open;

Future<void> quickInviteJourney(WidgetTester t) async {
  final service = UnifiedPlanFixtureService();
  await open(
      t,
      Scaffold(
          body: Builder(
              builder: (context) => TextButton(
                  child: const Text('Watch with someone'),
                  onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      useRootNavigator: true,
                      useSafeArea: true,
                      isScrollControlled: true,
                      builder: (_) => MovieWatchRequestSheet(
                          movieId: 348,
                          movieTitle: 'Alien',
                          requesterId: 'viewer',
                          friends: const [],
                          service: service,
                          onSuccess: () {},
                          onError: () {}))))));
  await t.tap(find.text('Watch with someone'));
  await t.pumpAndSettle();
  expect(find.text('Who’s watching?'), findsOneWidget);
  expect(find.text('Choose a film'), findsNothing);
  await t.enterText(find.byType(TextField), 'jam');
  await t.pumpAndSettle();
  expect(find.text('Robin'), findsNothing);
  await t.ensureVisible(find.text('Jamie'));
  await t.tap(find.text('Jamie'));
  await t.pumpAndSettle();
  await t.tap(find.text('Continue with Jamie'));
  await t.pumpAndSettle();
  expect(service.creates, isEmpty);
  await t.ensureVisible(find.byType(TextField));
  await t.enterText(find.byType(TextField), 'Popcorn?');
  await t.pumpAndSettle();
  await t.ensureVisible(find.text('Invite Jamie'));
  await t.tap(find.text('Invite Jamie'));
  await t.pumpAndSettle();
  final saved = service.creates.single;
  expect(saved['movies'], [348]);
  expect(saved['friendIds'], ['jamie']);
  expect(saved['schedule'], isNull);
  expect(saved['note'], 'Popcorn?');
  expect(find.text('Opened plan'), findsOneWidget);
}
