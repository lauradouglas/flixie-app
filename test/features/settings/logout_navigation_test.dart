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
import 'package:flixie_app/features/guest/data/first_open_store.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/guest/presentation/guest_home_screen.dart';
import 'package:flixie_app/features/authentication/presentation/pages/signup_screen.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/settings/presentation/pages/settings_screen.dart';
import 'package:flixie_app/features/settings/presentation/widgets/logout_sheet.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth_recovery_test.dart' show Firebase, Identity;
import '../guest/guest_router_test.dart' show GuestReferrals;
import '../movies/movie_detail_action_flow_test.dart' show ActionAnalytics;
import '../../support/api_fixture.dart';

class _Identity extends Identity {
  _Identity() : super('logout-fixture');
  @override
  List<fb.UserInfo> get providerData => [];
}

class _Session extends AuthService {
  _Session() : super(firebaseAuth: Firebase());
  final changes = StreamController<fb.User?>.broadcast(sync: true);
  fb.User? user;
  Completer<void>? signOutGate;
  bool emitAfterCompletion = false;
  @override
  Stream<fb.User?> get authStateChanges => changes.stream;
  @override
  fb.User? get currentUser => user;
  void emit(fb.User? value) {
    user = value;
    changes.add(value);
  }

  @override
  Future<void> signOut() async {
    await signOutGate?.future;
    if (emitAfterCompletion) {
      SchedulerBinding.instance.addPostFrameCallback((_) => emit(null));
    } else {
      emit(null);
    }
  }
}

class _Analytics extends ActionAnalytics {
  @override
  AnalyticsConsent get consent => AnalyticsConsent.unknown;
}

class _Auth extends AuthProvider {
  _Auth(AuthService session, Future<User?> Function(String) loadProfile)
      : super(session, MovieService(),
            prefetchAfterAuth: false,
            profileLoader: loadProfile,
            termsStatusLoader: () async => true);
  Future<void>? logout;
  @override
  Future<void> signOut() => logout = super.signOut();
}

Future<void> exerciseSettingsLogout(WidgetTester tester,
    {required bool deferredNativeLogout,
    bool startSignupBeforeNativeCompletes = false,
    bool authEventAfterCompletion = false}) async {
  SharedPreferences.setMockInitialValues({FirstOpenStore.welcomeSeenKey: true});
  GuestAccess.clear();
  useApiFixture(MockClient((request) async {
    expect(request.method, 'GET', reason: 'No real account mutations');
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
  final session = _Session()..emitAfterCompletion = authEventAfterCompletion;
  final auth = _Auth(
      session,
      (_) async => const User(
          id: 'logout-fixture',
          username: 'Fixture',
          email: 'fixture@example.invalid',
          iconColorId: 1,
          completedSetup: true,
          darkMode: true,
          watchedMovies: [],
          watchedShows: [],
          movieWatchlist: [],
          showWatchlist: [],
          favoriteMovies: [],
          favoriteShows: [],
          favoritePeople: [],
          favoriteGenres: []));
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
  session.emit(_Identity());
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
  unawaited(router.push('/settings'));
  await tester.pumpAndSettle();
  expect(find.byType(SettingsScreen), findsOneWidget);
  await tester.scrollUntilVisible(find.text('Log Out'), 500,
      scrollable: find
          .descendant(
              of: find.byType(SettingsScreen),
              matching: find.byType(Scrollable))
          .first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Log Out'));
  await tester.pumpAndSettle();
  if (deferredNativeLogout) session.signOutGate = Completer<void>();
  await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  if (deferredNativeLogout) {
    expect(auth.status, AuthStatus.unauthenticated);
    if (startSignupBeforeNativeCompletes) {
      // A signup link can arrive while the native sign-out call is pending.
      router.go('/auth/signup');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SignupScreen), findsOneWidget);
    }
    session.signOutGate!.complete();
  }
  await auth.logout;
  await tester.pumpAndSettle();
  expect(auth.status, AuthStatus.unauthenticated);
  expect(auth.dbUser, isNull);
  expect(find.byType(SettingsScreen), findsNothing,
      reason: 'Settings must leave without a Back tap after logout');
  expect(find.byType(LogoutSheet), findsNothing);
  expect(
      find.byType(
          startSignupBeforeNativeCompletes ? SignupScreen : GuestHomeScreen),
      findsOneWidget,
      reason:
          'A completed, dismissed logout must not overwrite newer navigation');
  expect(router.canPop(), isFalse,
      reason: 'Back must not reopen the signed-in Settings route');
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox());
}

void main() {
  for (final deferred in [false, true]) {
    testWidgets(
        'Settings logout leaves (native deferred: $deferred)',
        (tester) =>
            exerciseSettingsLogout(tester, deferredNativeLogout: deferred),
        variant: const TargetPlatformVariant(
            {TargetPlatform.android, TargetPlatform.iOS}));
  }
  testWidgets(
      'late native logout completion preserves a new signup link',
      (tester) => exerciseSettingsLogout(tester,
          deferredNativeLogout: true, startSignupBeforeNativeCompletes: true));
  testWidgets(
      'Settings leaves when native auth reports logout after completion',
      (tester) => exerciseSettingsLogout(tester,
          deferredNativeLogout: false, authEventAfterCompletion: true));
}
