// Cold router/auth restoration with fictional saved account records only.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/authentication/presentation/widgets/signup_purpose_choices.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/app/router/signup_resume_test.dart' show ResumeSignupAuth;
import '../test/features/guest/guest_router_test.dart' show GuestReferrals;
import '../test/features/movies/movie_detail_action_flow_test.dart'
    show ActionAnalytics;

void main() {
  patrolTest(
      'unfinished setup returns to the chooser after cold auth and router recreation',
      ($) async {
    SharedPreferences.setMockInitialValues({});
    // Each pass reconstructs the router/account bootstrap with no GuestAccess
    // session, as after updating or relaunching the app. This does not simulate
    // real Firebase process-death persistence or create any real account data.
    for (var launch = 0; launch < 2; launch++) {
      GuestAccess.clear();
      final auth = ResumeSignupAuth()..current = AuthStatus.unknown;
      final analytics = ActionAnalytics();
      final router = buildRouter(auth, analytics, GuestReferrals());
      if (launch == 1) router.go('/people/123');
      try {
        await $.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
          ],
          child: MaterialApp.router(
              routerConfig: router, theme: AppTheme.darkTheme),
        ));
        auth.restoreSession();
        await $.pumpAndSettle();
        expect(find.text('What brings you to Flixie?'), findsOneWidget);
        expect(find.text('Choose an avatar'), findsOneWidget);
        expect(find.text('What stays with you?'), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(auth.libraryReads, 1);
        expect(GuestAccess.journey!.path, launch == 0 ? '/' : '/people/123');
        expect(auth.dbUser!.completedSetup, isFalse);
        auth.libraryGate.complete();
        await $.pumpAndSettle();
        final choices = $.tester
            .widget<SignupPurposeChoices>(find.byType(SignupPurposeChoices));
        expect(choices.watchlistComplete, isTrue);
        expect(choices.favouritesComplete, isTrue);
        expect(choices.logComplete, isTrue);
        expect(choices.avatarComplete, isTrue);
        expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(4));
        expect(auth.libraryReads, 1);
        expect(auth.dbUser!.completedSetup, isFalse);
        expect($.tester.takeException(), isNull);
      } finally {
        if (!auth.libraryGate.isCompleted) auth.libraryGate.complete();
        await $.pumpWidget(const SizedBox());
        router.dispose();
        auth.dispose();
        analytics.dispose();
        GuestAccess.clear();
      }
    }
  });
}
