import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol_finders/patrol_finders.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../patrol_test/support/pick_navigation_journey.dart';
import '../../support/pick_navigation_fixture.dart';

void main() {
  testWidgets('a direct picker link can return Home without a previous route',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    final f = PickNavigationFixture();
    addTearDown(f.dispose);
    await f.install();
    f.router.go('/pick-for-us');
    await t.pumpWidget(f.app());
    await t.pumpAndSettle();
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    expect(f.router.routeInformationProvider.value.uri.path, '/');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  patrolWidgetTest(
      'Watchlist retains search and contextual picks return to Social and groups',
      pickNavigationJourney);
  for (final switchAccount in [false, true]) {
    testWidgets(
        'in-flight pick ${switchAccount ? 'is discarded on account change' : 'is discarded when the picker closes'}',
        (t) async {
      SharedPreferences.setMockInitialValues({});
      final f = PickNavigationFixture()..pickerGate = Completer<void>();
      addTearDown(f.dispose);
      await f.install();
      f.router.go('/social');
      await t.pumpWidget(f.app());
      await t.pumpAndSettle();
      f.router.push('/pick-for-us');
      await t.pumpAndSettle();
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
      await t.tap(find.text('Find my film'));
      await t.pump();
      expect(f.picks, 1);
      if (switchAccount) {
        f.changeAccount();
      } else {
        await t.tap(find.byTooltip('Close picker'));
      }
      await t.pumpAndSettle();
      f.pickerGate!.complete();
      await t.pumpAndSettle();
      if (!switchAccount) {
        expect(find.text('Pick together'), findsOneWidget);
        expect(find.text('Alien'), findsNothing);
        expect(f.backend.events.where((e) => e.$1 == 'picker_results_returned'),
            isEmpty);
      } else {
        expect(find.text('Continue'), findsOneWidget);
        expect(find.text('Alien'), findsNothing);
        expect(f.backend.events.where((e) => e.$1 == 'picker_results_returned'),
            isEmpty);
      }
      expect(f.picks, 1);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
  testWidgets('switching accounts clears a retained picker result', (t) async {
    SharedPreferences.setMockInitialValues({});
    final f = PickNavigationFixture();
    addTearDown(f.dispose);
    await f.install();
    f.router.go('/social');
    await t.pumpWidget(f.app());
    await t.pumpAndSettle();
    f.router.push('/pick-for-us');
    await t.pumpAndSettle();
    await t.tap(find.text('Continue'));
    await t.pumpAndSettle();
    await t.tap(find.text('Find my film'));
    await t.pumpAndSettle();
    expect(find.text('Alien'), findsOneWidget);
    f.changeAccount();
    await t.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Alien'), findsNothing);
    expect(f.picks, 1);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
