import 'dart:async';

import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/authentication/presentation/pages/signup_journey_page.dart';
import 'package:flixie_app/features/authentication/presentation/widgets/signup_purpose_choices.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/models/favorite_movie.dart';
import 'package:flixie_app/models/profile_avatar.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watched_movie.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/guest/guest_router_test.dart' show GuestReferrals;
import '../../features/movies/movie_detail_action_flow_test.dart'
    show ActionAnalytics;
import 'watch_invite_startup_test.dart' show InviteAuth;

class ResumeSignupAuth extends InviteAuth {
  User profile = const User(
      id: 'fixture',
      username: 'FilmFan',
      email: 'fixture@example.invalid',
      iconColorId: 1,
      completedSetup: false,
      darkMode: true,
      avatar: ProfileAvatar(
          id: 1,
          key: 'cat',
          displayName: 'Black cat',
          storagePath: 'fixture/cat.png',
          imageUrl: 'https://fixture.invalid/cat.png'));
  final libraryGate = Completer<void>();
  int libraryReads = 0;
  bool failLibrary = false;

  @override
  String? get libraryError => failLibrary ? 'Fixture offline' : null;

  @override
  User? get dbUser => current == AuthStatus.authenticated ? profile : null;

  void restoreSession() {
    current = AuthStatus.authenticated;
    notifyListeners();
  }

  @override
  Future<bool> ensureLibraryLoaded() async {
    libraryReads++;
    final owner = profile.id;
    await libraryGate.future;
    if (current != AuthStatus.authenticated || profile.id != owner) {
      return false;
    }
    if (failLibrary) return false;
    profile = profile.copyWith(
        movieWatchlist: [
          const WatchlistMovie(id: 'saved', userId: 'fixture', movieId: 348)
        ],
        favoriteMovies: [
          const FavoriteMovie(id: 'favourite', userId: 'fixture', movieId: 557)
        ],
        watchedMovies: [
          const WatchedMovie(id: 'watch', userId: 'fixture', movieId: 348)
        ],
        showWatchlist: [],
        favoriteShows: [],
        watchedShows: [],
        favoritePeople: [],
        favoriteGenres: []);
    notifyListeners();
    return true;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GuestAccess.clear();
  });
  tearDown(GuestAccess.clear);

  for (final destination in [
    '/',
    '/social',
    '/people/123',
    '/movies/348?source=shared_link'
  ]) {
    testWidgets(
        'unfinished account resumes the new chooser after restart: $destination',
        (tester) async {
      final auth = InviteAuth()..current = AuthStatus.authenticated;
      final analytics = ActionAnalytics();
      final router = buildRouter(auth, analytics, GuestReferrals());
      late BuildContext context;
      await tester.pumpWidget(MaterialApp(home: Builder(builder: (value) {
        context = value;
        return const SizedBox();
      })));
      try {
        router.go(destination);
        final match = await router.routeInformationParser
            .parseRouteInformationWithDependencies(
                router.routeInformationProvider.value, context);
        expect(match.uri.path, '/signup-journey');
        expect(GuestAccess.journey!.userId, 'fixture');
        expect(GuestAccess.journey!.action, 'home');
        expect(GuestAccess.journey!.path, destination);
        expect(GuestAccess.journey!.restoreProgress, isTrue);
        expect(GuestAccess.journey!.handoff, isFalse);
        expect(auth.dbUser!.completedSetup, isFalse);
      } finally {
        await tester.pumpWidget(const SizedBox());
        router.dispose();
        auth.dispose();
        analytics.dispose();
      }
    });
  }

  for (final failLibrary in [false, true]) {
    testWidgets(
        'cold session restores the chooser without blocking on progress; library failure $failLibrary',
        (tester) async {
      final auth = ResumeSignupAuth()
        ..current = AuthStatus.unknown
        ..failLibrary = failLibrary;
      final analytics = ActionAnalytics();
      final router = buildRouter(auth, analytics, GuestReferrals());
      try {
        await tester.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
          ],
          child: MaterialApp.router(
              routerConfig: router, theme: AppTheme.darkTheme),
        ));
        auth.restoreSession();
        for (var frame = 0; frame < 10; frame++) {
          await tester.pump();
        }
        expect(find.byType(SignupJourneyPage), findsOneWidget);
        expect(find.text('What stays with you?'), findsNothing);
        expect(find.text('What brings you to Flixie?'), findsOneWidget);
        expect(find.text('Choose an avatar'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(
            ModalRoute.of(tester.element(find.byType(SignupJourneyPage)))!
                .animation!
                .value,
            1);
        expect(auth.libraryReads, 1);
        expect(auth.libraryGate.isCompleted, isFalse);
        expect(
            tester
                .widget<SignupPurposeChoices>(find.byType(SignupPurposeChoices))
                .avatarComplete,
            isTrue);

        auth.libraryGate.complete();
        await tester.pumpAndSettle();
        final choices = tester
            .widget<SignupPurposeChoices>(find.byType(SignupPurposeChoices));
        expect(choices.watchlistComplete, !failLibrary);
        expect(choices.favouritesComplete, !failLibrary);
        expect(choices.logComplete, !failLibrary);
        expect(choices.avatarComplete, isTrue);
        expect(choices.busy, isFalse);
        expect(auth.libraryReads, 1);
        expect(auth.dbUser!.completedSetup, isFalse);
        expect(tester.takeException(), isNull);
      } finally {
        if (!auth.libraryGate.isCompleted) auth.libraryGate.complete();
        await tester.pumpWidget(const SizedBox());
        router.dispose();
        auth.dispose();
        analytics.dispose();
      }
    });
  }

  for (final (link, expected) in [
    ('/onboarding', '/'),
    ('/onboarding?next=%2Fsocial', '/social'),
    ('/onboarding?next=https%3A%2F%2Funtrusted.invalid', '/'),
  ]) {
    testWidgets('retired setup link opens the current chooser: $link',
        (tester) async {
      final auth = InviteAuth()..current = AuthStatus.authenticated;
      final analytics = ActionAnalytics();
      final router = buildRouter(auth, analytics, GuestReferrals());
      late BuildContext context;
      await tester.pumpWidget(MaterialApp(home: Builder(builder: (value) {
        context = value;
        return const SizedBox();
      })));
      try {
        router.go(link);
        final match = await router.routeInformationParser
            .parseRouteInformationWithDependencies(
                router.routeInformationProvider.value, context);
        expect(match.uri.path, '/signup-journey');
        expect(GuestAccess.journey!.path, expected);
        expect(GuestAccess.journey!.action, 'home');
        expect(auth.dbUser!.completedSetup, isFalse);
      } finally {
        await tester.pumpWidget(const SizedBox());
        router.dispose();
        auth.dispose();
        analytics.dispose();
      }
    });
  }

  testWidgets(
      'restart recovery preserves profile/terms guards and completed accounts',
      (tester) async {
    final auth = InviteAuth()..current = AuthStatus.authenticated;
    final analytics = ActionAnalytics();
    final router = buildRouter(auth, analytics, GuestReferrals());
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (value) {
      context = value;
      return const SizedBox();
    })));
    Future<String> parse(String path) async {
      router.go(path);
      return (await router.routeInformationParser
              .parseRouteInformationWithDependencies(
                  router.routeInformationProvider.value, context))
          .uri
          .path;
    }

    try {
      auth.profileNeeded = true;
      expect(await parse('/'), '/auth/signup');
      expect(GuestAccess.journey, isNull);
      auth.profileNeeded = false;
      auth.acceptedTerms = false;
      expect(await parse('/'), '/terms-required');
      expect(GuestAccess.journey, isNull);
      auth.acceptedTerms = true;
      expect(await parse('/terms-required'), '/signup-journey');
      expect(GuestAccess.journey!.userId, 'fixture');

      GuestAccess.clear();
      auth.setup = true;
      expect(await parse('/'), '/');
      expect(GuestAccess.journey, isNull);
      expect(await parse('/auth/login'), '/');
      expect(GuestAccess.journey, isNull);
      expect(await parse('/onboarding?next=%2Fsocial'), '/social');
      expect(GuestAccess.journey, isNull);
    } finally {
      await tester.pumpWidget(const SizedBox());
      router.dispose();
      auth.dispose();
      analytics.dispose();
    }
  });
}
