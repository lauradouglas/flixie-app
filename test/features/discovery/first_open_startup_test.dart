import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'package:flixie_app/features/discovery/presentation/pages/first_open_intro_screen.dart';
import 'support/first_open_startup_fixture.dart';

void main() {
  testWidgets(
      'cold auth refreshes cannot consume the welcome before it appears',
      (tester) async {
    final fixture = FirstOpenStartupFixture();
    await fixture.install();
    addTearDown(() async {
      fixture.releaseStorage();
      await tester.pumpWidget(const SizedBox());
      fixture.dispose();
    });
    await tester.pumpWidget(fixture.app());
    await tester.pump();
    fixture.auth.resolveGuest();
    await tester.pump();
    // Production auth schedules both its initial callback and its status change
    // notification. The second refresh can arrive while a native prefs write
    // from the first redirect is still pending.
    fixture.auth.resolveGuest();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(FirstOpenIntroScreen), findsOneWidget);
    expect(find.text('Help make Flixie better'), findsNothing);
    expect(fixture.backend.collectionStates, everyElement(false));
    expect(fixture.requests, isEmpty);
    fixture.releaseStorage();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byType(FirstOpenIntroScreen), findsOneWidget,
        reason:
            'First launch resolved to ${fixture.router.routerDelegate.currentConfiguration.uri}');
    expect(find.text('Help make Flixie better'), findsNothing);
    expect(fixture.consent.value, AnalyticsConsent.unknown);
    await tester.tap(find.text('Keep exploring'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Help make Flixie better'), findsOneWidget);
    await tester.ensureVisible(find.text('Decline'));
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    expect(fixture.consent.value, AnalyticsConsent.declined);
  });
}
