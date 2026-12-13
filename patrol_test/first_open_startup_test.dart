import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'package:flixie_app/features/discovery/presentation/pages/first_open_intro_screen.dart';
import '../test/features/discovery/support/first_open_startup_fixture.dart';

void main() {
  for (final allow in [false, true]) {
    patrolTest('fresh auth boot shows welcome before consent allow=$allow',
        ($) async {
      final fixture = FirstOpenStartupFixture();
      await fixture.install();
      final tester = $.tester;
      try {
        await tester.pumpWidget(fixture.app());
        await tester.pump();
        fixture.auth.resolveGuest();
        await tester.pump();
        fixture.auth.resolveGuest();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(FirstOpenIntroScreen), findsOneWidget);
        expect(find.text('Help make Flixie better'), findsNothing);
        expect(fixture.backend.collectionStates, everyElement(false));
        expect(fixture.requests, isEmpty);
        fixture.releaseStorage();
        await tester.pumpAndSettle();
        for (var page = 0; page < 3; page++) {
          await tester.tap(find.byTooltip('Next'));
          await tester.pumpAndSettle();
          expect(find.text('Help make Flixie better'), findsNothing);
        }
        await tester.tap(find.text('Keep exploring'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(find.text('Help make Flixie better'), findsOneWidget);
        final choice = find.text(allow ? 'Allow analytics' : 'Decline');
        await tester.ensureVisible(choice);
        await tester.tap(choice);
        await tester.pumpAndSettle();
        expect(fixture.consent.value,
            allow ? AnalyticsConsent.accepted : AnalyticsConsent.declined);
        expect(fixture.requests.every((request) => request.method == 'GET'),
            isTrue);
        expect(tester.takeException(), isNull);
      } finally {
        fixture.releaseStorage();
        await tester.pumpWidget(const SizedBox());
        fixture.dispose();
      }
    }, tags: ['discovery']);
  }
}
