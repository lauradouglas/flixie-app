import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../test/features/discovery/support/discovery_fixture.dart';
import 'discovery_test.dart' show captureDiscovery;

void main() {
  patrolTest('welcome greeting introduces only the first slide', ($) async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final fixture = DiscoveryFixture()..install();
    final captureKey = GlobalKey();
    await $.pumpWidgetAndSettle(RepaintBoundary(
        key: captureKey, child: fixture.app(textScale: 1.5)));
    final tester = $.tester;
    expect(find.text('Welcome to Flixie'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Keep exploring'), findsOneWidget);
    await captureDiscovery(tester, captureKey, 'welcome-greeting');
    await tester.tap(find.byTooltip('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Flixie'), findsNothing);
    await tester.tap(find.byTooltip('Slide 1: Pick for Us'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Flixie'), findsOneWidget);
    expect(fixture.requests, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    fixture.dispose();
  }, tags: ['discovery']);
}
