import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/app/theme/appearance_controller.dart';
import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/auth/auth_service.dart';
import 'package:flixie_app/core/legal/terms_acceptance_screen.dart';
import 'package:flixie_app/core/navigation/current_route.dart';
import 'package:flixie_app/features/authentication/presentation/pages/signup_screen.dart';
import 'package:flixie_app/features/guest/data/first_open_store.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/guest/presentation/guest_home_screen.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/settings/presentation/pages/settings_screen.dart';
import 'package:flixie_app/features/settings/presentation/widgets/delete_account_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth_recovery_test.dart' show Firebase, Identity, libraryProfile;
import '../../support/api_fixture.dart';
import '../guest/guest_router_test.dart' show GuestReferrals;
import '../movies/movie_detail_action_flow_test.dart' show ActionAnalytics;

class _PasswordProvider implements fb.UserInfo {
  @override
  String get providerId => 'password';
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Identity extends Identity {
  _Identity(this.passwordAccount) : super('delete-fixture');
  final bool passwordAccount;
  @override
  List<fb.UserInfo> get providerData =>
      passwordAccount ? [_PasswordProvider()] : [];
}

class _Session extends AuthService {
  _Session() : super(firebaseAuth: Firebase());
  final changes = StreamController<fb.User?>.broadcast(sync: true);
  fb.User? user;
  String? confirmedPassword;
  bool delayedAuthEvent = false;
  Completer<void>? nativeGate;
  @override
  Stream<fb.User?> get authStateChanges => changes.stream;
  @override
  fb.User? get currentUser => user;
  void emit(fb.User? value) {
    user = value;
    changes.add(value);
  }

  @override
  Future<void> prepareAccountDeletion(String password) async {
    confirmedPassword = password;
  }

  @override
  Future<String> refreshIdToken() async => 'fictional-deletion-token';

  @override
  Future<void> signOut() async {
    if (delayedAuthEvent) {
      SchedulerBinding.instance.addPostFrameCallback((_) => emit(null));
    } else {
      emit(null);
    }
    await nativeGate?.future;
  }
}

class _Analytics extends ActionAnalytics {
  @override
  AnalyticsConsent get consent => AnalyticsConsent.unknown;
}

class _Auth extends AuthProvider {
  _Auth(_Session session, {required bool fromTerms})
      : super(session, MovieService(),
            prefetchAfterAuth: false,
            profileLoader: (_) async => libraryProfile('delete-fixture'),
            termsStatusLoader: () async => !fromTerms);
  Future<String?>? deletion;
  @override
  Future<String?> deleteAccount(String password) =>
      deletion = super.deleteAccount(password);
}

/// Production router and AuthProvider; only Auth/network boundaries are fake.
/// The destructive endpoint is intercepted and cannot reach a real account.
Future<void> exerciseAccountDeletion(WidgetTester tester,
    {bool fromTerms = false,
    bool delayedAuthEvent = false,
    bool fails = false,
    bool openSignupWhileDeleting = false,
    bool revisitTermsAfterSignOut = false,
    bool cancel = false,
    bool passwordAccount = true}) async {
  SharedPreferences.setMockInitialValues({FirstOpenStore.welcomeSeenKey: true});
  GuestAccess.clear();
  final deleteGate = Completer<void>();
  var deleteCalls = 0;
  useApiFixture(MockClient((request) async {
    if (request.method == 'POST') {
      expect(request.url.path, '/users/delete-fixture/delete-account');
      expect(jsonDecode(request.body), <String, dynamic>{});
      deleteCalls++;
      await deleteGate.future;
      return fails
          ? http.Response(
              jsonEncode({'message': 'Deletion fixture failed.'}), 503)
          : http.Response('{}', 200);
    }
    expect(request.method, 'GET');
    Object body = [];
    if (request.url.path.endsWith('/activity')) {
      body = {'items': [], 'nextCursor': null};
    }
    if (request.url.path == '/guest/home') {
      body = {'activity': [], 'trending': [], 'cinema': []};
    }
    if (request.url.path.endsWith('/watch-providers')) {
      body = {'watchProviders': []};
    }
    return http.Response(jsonEncode(body), 200);
  }));
  final session = _Session()..delayedAuthEvent = delayedAuthEvent;
  final auth = _Auth(session, fromTerms: fromTerms);
  final analytics = _Analytics();
  final appearance =
      AppearanceController(await SharedPreferences.getInstance());
  final router = buildRouter(auth, analytics, GuestReferrals());
  addTearDown(() async {
    router.dispose();
    auth.dispose();
    analytics.dispose();
    appearance.dispose();
    await session.changes.close();
    GuestAccess.clear();
  });
  session.emit(_Identity(passwordAccount));
  router.go('/profile');
  await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
        ChangeNotifierProvider<AppearanceController>.value(value: appearance),
      ],
      child:
          MaterialApp.router(theme: AppTheme.darkTheme, routerConfig: router)));
  await tester.pumpAndSettle();
  expect(auth.status, AuthStatus.authenticated);
  if (fromTerms) {
    expect(find.byType(TermsAcceptanceScreen), findsOneWidget);
  } else {
    unawaited(router.push('/settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Delete account'), 500,
        scrollable: find
            .descendant(
                of: find.byType(SettingsScreen),
                matching: find.byType(Scrollable))
            .first);
  }
  // The last Settings row can already be built just beyond the viewport.
  await Scrollable.ensureVisible(tester.element(find.text('Delete account')),
      alignment: .5);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Delete account'));
  await tester.pumpAndSettle();
  expect(find.text('Delete your account?'), findsOneWidget);
  final confirm = find.widgetWithText(FilledButton, 'Delete account');
  expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
  if (cancel) {
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(deleteCalls, 0);
    expect(auth.deletion, isNull);
    expect(auth.status, AuthStatus.authenticated);
    expect(find.byType(DeleteAccountButton), findsOneWidget);
    expect(find.text('Delete your account?'), findsNothing);
    expect(find.text('Deleting your account…'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    return;
  }
  if (passwordAccount) {
    await tester.enterText(
        find.widgetWithText(TextField, 'Current password'), 'fixture-password');
  } else {
    expect(find.widgetWithText(TextField, 'Current password'), findsNothing);
  }
  await tester.enterText(
      find.widgetWithText(TextField, 'Type DELETE to confirm'), 'DELETE');
  await tester.pump();
  await tester.ensureVisible(confirm);
  await tester.tap(confirm);
  // The confirmation's reverse animation completes before progress opens.
  // Bound the wait without settling an intentionally ongoing progress spinner.
  for (var frame = 0;
      frame < 20 && find.text('Deleting your account…').evaluate().isEmpty;
      frame++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(find.text('Deleting your account…'), findsOneWidget);
  expect(find.text('Delete your account?'), findsNothing);
  expect(deleteCalls, 1);
  await tester.binding.handlePopRoute();
  await tester.pump();
  expect(find.text('Deleting your account…'), findsOneWidget);
  if (openSignupWhileDeleting || revisitTermsAfterSignOut) {
    session.nativeGate = Completer<void>();
  }
  deleteGate.complete();
  if (openSignupWhileDeleting || revisitTermsAfterSignOut) {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(auth.status, AuthStatus.unauthenticated);
    // Revisit Terms to model a stale redirect being refreshed after sign-out.
    router.go(openSignupWhileDeleting ? '/auth/signup' : '/terms-required');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    if (openSignupWhileDeleting) {
      expect(currentRouterUri(router).path, '/auth/signup');
    }
    session.nativeGate!.complete();
  }
  await auth.deletion;
  await tester.pumpAndSettle();
  final destination =
      find.byType(openSignupWhileDeleting ? SignupScreen : GuestHomeScreen);
  if (!fails) {
    // Native routing can finish asynchronous redirects after animations settle.
    // Keep the outcome assertion bounded and include the final route on failure.
    for (var frame = 0; frame < 30 && destination.evaluate().isEmpty; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
  expect(session.confirmedPassword, passwordAccount ? 'fixture-password' : '');
  expect(find.text('Deleting your account…'), findsNothing);
  if (fails) {
    expect(auth.status, AuthStatus.authenticated);
    expect(auth.dbUser, isNotNull);
    expect(
        find.text(
            'Flixie is having trouble responding. Please try again shortly.'),
        findsOneWidget);
    expect(find.byType(fromTerms ? TermsAcceptanceScreen : SettingsScreen),
        findsOneWidget);
  } else {
    expect(auth.status, AuthStatus.unauthenticated);
    expect(auth.dbUser, isNull);
    expect(find.byType(SettingsScreen), findsNothing,
        reason: 'Deletion must leave Settings without a Back tap');
    expect(find.byType(TermsAcceptanceScreen), findsNothing);
    expect(destination, findsOneWidget,
        reason: 'Deletion ended at ${currentRouterUri(router)}');
    expect(currentRouterUri(router).path,
        openSignupWhileDeleting ? '/auth/signup' : '/');
    expect(router.canPop(), isFalse,
        reason: 'Back must not reopen the deleted account');
  }
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox());
}

void main() {
  for (final delayed in [false, true]) {
    testWidgets(
        'Settings deletion opens guest Home (delayed auth event: $delayed)',
        (tester) => exerciseAccountDeletion(tester, delayedAuthEvent: delayed),
        variant: const TargetPlatformVariant(
            {TargetPlatform.android, TargetPlatform.iOS}));
  }
  testWidgets('deletion from Terms opens guest Home',
      (tester) => exerciseAccountDeletion(tester, fromTerms: true));
  testWidgets(
      'a stale Terms route after deletion opens guest Home',
      (tester) => exerciseAccountDeletion(tester,
          fromTerms: true, revisitTermsAfterSignOut: true));
  testWidgets('deletion without a password opens guest Home',
      (tester) => exerciseAccountDeletion(tester, passwordAccount: false));
  testWidgets('failed deletion keeps Settings and shows the error',
      (tester) => exerciseAccountDeletion(tester, fails: true));
  testWidgets(
      'failed deletion keeps Terms and shows the error',
      (tester) =>
          exerciseAccountDeletion(tester, fromTerms: true, fails: true));
  testWidgets('cancel never deletes or leaves Settings',
      (tester) => exerciseAccountDeletion(tester, cancel: true));
  testWidgets(
      'late deletion completion preserves an opened signup link',
      (tester) =>
          exerciseAccountDeletion(tester, openSignupWhileDeleting: true));
}
