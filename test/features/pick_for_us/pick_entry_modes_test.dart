import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/pick_for_us/pick_for_us_screen.dart';
import 'package:flixie_app/models/group.dart';
import 'people_baseline_test.dart' show CountingPickService;
import '../../pick_for_us_test.dart' show scroll;

void main() {
  testWidgets('together entry loads friends and requires an explicit viewer',
      (t) async {
    final service = CountingPickService();
    await t.pumpWidget(MaterialApp(
        home: PickForUsScreen(
            userId: 'fixture', service: service, initialCompany: 'friend')));
    await t.pumpAndSettle();
    expect(find.text('Pick together'), findsOneWidget);
    expect(service.friendReads, 1);
    expect(service.groupReads, 0);
    await t.tap(find.text('Continue'));
    await t.pumpAndSettle();
    expect(
        t
            .widget<FilledButton>(find.widgetWithText(
                FilledButton, 'Choose a friend to continue'))
            .onPressed,
        isNull);
    await scroll(t, find.text('Alex'), 180);
    await t.tap(find.text('Alex'));
    await t.pumpAndSettle();
    expect(
        t
            .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Find our film'))
            .onPressed,
        isNotNull);
    expect(service.friendReads, 1);
    expect(t.takeException(), isNull);
  });

  for (final allowed in [true, false]) {
    testWidgets(
        'group entry ${allowed ? 'preselects an accepted group' : 'rejects a missing group'}',
        (t) async {
      final service = CountingPickService();
      await t.pumpWidget(MaterialApp(
          home: PickForUsScreen(
              userId: 'fixture',
              service: service,
              initialCompany: 'group',
              initialGroupId: allowed ? 'fixture-group' : 'missing-group')));
      await t.pumpAndSettle();
      expect(service.groupReads, 1);
      expect(service.friendReads, 0);
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
      if (allowed) {
        await scroll(t, find.text('Alien fans'), 180);
        expect(find.text('Edit'), findsWidgets);
      }
      expect(
          t
              .widget<FilledButton>(find.widgetWithText(FilledButton,
                  allowed ? 'Find our film' : 'Choose a group to continue'))
              .onPressed,
          allowed ? isNotNull : isNull);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('oversized initial group cannot start a pick', (t) async {
    final service = _LargeGroup();
    await t.pumpWidget(MaterialApp(
        home: PickForUsScreen(
            userId: 'fixture',
            service: service,
            initialCompany: 'group',
            initialGroupId: 'fixture-group')));
    await t.pumpAndSettle();
    await t.tap(find.text('Continue'));
    await t.pumpAndSettle();
    expect(
        t
            .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Choose a group to continue'))
            .onPressed,
        isNull);
    expect(t.takeException(), isNull);
  });
}

class _LargeGroup extends CountingPickService {
  @override
  Future<List<Group>> groups(String id) async => const [
        Group(
            id: 'fixture-group',
            name: 'Big film club',
            ownerId: 'fixture',
            memberCount: 13)
      ];
}
