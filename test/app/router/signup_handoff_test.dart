import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/authentication/presentation/pages/signup_journey_page.dart';
import 'package:flixie_app/features/authentication/presentation/pages/signup_screen.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/guest/guest_router_test.dart' show GuestReferrals;
import '../../features/movies/movie_detail_action_flow_test.dart'
    show ActionAnalytics;
import 'watch_invite_startup_test.dart' show InviteAuth;

class _SignupAuth extends InviteAuth {
  int created = 0;
  int completed = 0;

  @override
  Future<bool> beginAvatarSignUp({
    required bool termsAccepted,
    bool communitySharing = true,
    required String email,
    required String password,
    required String displayName,
    required String username,
    int? languageId,
    int? countryId,
    String? referralCode,
  }) async {
    expect(termsAccepted, isTrue);
    expect(displayName, 'Film Fan');
    created++;
    return true;
  }

  @override
  Future<bool> completeSignupWithDefaultAvatar() async {
    completed++;
    current = AuthStatus.authenticated;
    notifyListeners();
    return true;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GuestAccess.clear();
    ApiClient.useClientForTesting(MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/users/NewMovieFan/exists');
      return http.Response('false', 200);
    }));
  });
  tearDown(() {
    GuestAccess.clear();
    ApiClient.useClientForTesting(null);
  });

  for (final reduced in [false, true]) {
    testWidgets(
        'completed signup reveals the content wizard immediately, reduced motion $reduced',
        (tester) async {
      final auth = _SignupAuth()..current = AuthStatus.unauthenticated;
      final analytics = ActionAnalytics();
      final router = buildRouter(auth, analytics, GuestReferrals());
      router.go('/auth/signup');
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.darkTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: child!,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(SignupScreen), findsOneWidget);

      GuestAccess.beginGeneralSignup('home');
      for (final (label, value) in [
        ('Display name', 'Film Fan'),
        ('Username', 'NewMovieFan'),
        ('Email Address', 'new@example.invalid'),
        ('Password', 'Flixie123!'),
        ('Confirm Password', 'Flixie123!'),
      ]) {
        final field = find.byWidgetPredicate((widget) =>
            widget is TextField && widget.decoration?.labelText == label);
        await tester.ensureVisible(field);
        await tester.enterText(field, value);
      }
      final agreement = find.text('I agree to the Terms of Use');
      await tester.ensureVisible(agreement);
      await tester.tap(agreement);
      final submit = find.text('Continue');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      // Flush the asynchronous auth redirect without advancing animation time.
      for (var frame = 0; frame < 8; frame++) {
        await tester.pump();
      }
      expect(auth.created, 1);
      expect(auth.completed, 1);
      expect(find.byType(SignupJourneyPage), findsOneWidget);
      final route =
          ModalRoute.of(tester.element(find.byType(SignupJourneyPage)))!;
      expect(route.animation!.value, 1,
          reason: 'The wizard must be fully visible on its first frame.');
      expect(route.transitionDuration, Duration.zero);
      expect(find.byType(SignupScreen, skipOffstage: false), findsNothing);
      expect(find.text('Find something for my watchlist'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      router.dispose();
      auth.dispose();
      analytics.dispose();
    },
        variant: const TargetPlatformVariant(
            {TargetPlatform.iOS, TargetPlatform.android}));
  }
}
