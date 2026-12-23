import 'dart:async';

import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/profile/data/milestone_badge_cache.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_milestone_badges.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth_recovery_test.dart' show Prefetch, profile, libraryProfile;
import '../../home_startup_recovery_test.dart' show Session;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MilestoneBadgeCache.instance.clear();
  });
  tearDown(() {
    MilestoneBadgeCache.instance.clear();
    ApiClient.useClientForTesting(null);
  });

  for (final spec in [
    (terms: false, setup: true),
    (terms: true, setup: false),
  ]) {
    testWidgets(
        'background reads wait for terms=${spec.terms} setup=${spec.setup}',
        (tester) async {
      final session = Session();
      var libraryReads = 0, badgeReads = 0;
      ApiClient.useClientForTesting(MockClient((_) async {
        badgeReads++;
        return http.Response('{"badges":[]}', 200);
      }));
      final auth = AuthProvider(session, MovieService(),
          prefetchCoordinator: Prefetch(),
          startupProfileLoader: (id) async =>
              profile(id).copyWith(completedSetup: spec.setup),
          profileLoader: (id) async {
            libraryReads++;
            return libraryProfile(id);
          },
          termsStatusLoader: () async => spec.terms);
      try {
        session.events.add(session.identity);
        await tester.pump();
        await tester.pump();
        await tester.pump();
        expect(auth.status, AuthStatus.authenticated);
        expect(libraryReads, 0);
        expect(badgeReads, 0);
      } finally {
        auth.dispose();
        await session.events.close();
      }
    });
  }

  testWidgets(
      'first paint warms badges but only a library consumer requests collections',
      (tester) async {
    final session = Session();
    final library = Completer<User>();
    final badges = Completer<http.Response>();
    var libraryReads = 0, badgeReads = 0, taps = 0;
    ApiClient.useClientForTesting(MockClient((request) {
      expect(request.method, 'GET');
      expect(request.url.path, endsWith('/milestone-badges'));
      badgeReads++;
      return badges.future;
    }));
    final auth = AuthProvider(session, MovieService(),
        prefetchCoordinator: Prefetch(),
        startupProfileLoader: (id) async =>
            profile(id).copyWith(profileBadges: ['FOUNDER']),
        profileLoader: (_) {
          libraryReads++;
          return library.future;
        },
        termsStatusLoader: () async => true);
    try {
      session.events.add(session.identity);
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: TextButton(
                  onPressed: () => taps++, child: const Text('Open page')))));
      await tester.pump();
      await tester.pump();
      expect(auth.status, AuthStatus.authenticated);
      expect(auth.libraryReady, isFalse);
      expect(auth.isPrefetching, isFalse);
      expect(libraryReads, 0);
      expect(badgeReads, 1);
      await tester.tap(find.text('Open page'));
      expect(taps, 1);

      // Opening the profile joins the background badge request; its header does
      // not wait for either the badge response or saved collections.
      await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: MaterialApp(
              home: Scaffold(
                  body: ProfileMilestoneBadges(
                      userId: session.identity.uid,
                      editable: true,
                      identityBadges: auth.dbUser!.profileBadges)))));
      await tester.pump();
      expect(find.text('Loading badges…'), findsOneWidget);
      expect(badgeReads, 1);
      badges.complete(http.Response('{"badges":[]}', 200));
      await tester.pumpAndSettle();
      expect(find.text('Customise badges'), findsOneWidget);
      expect(auth.libraryReady, isFalse);
      expect(libraryReads, 0);
      final loading = auth.ensureLibraryLoaded();
      library.complete(libraryProfile(session.identity.uid));
      expect(await loading, isTrue);
      await tester.pumpAndSettle();
      expect(auth.libraryReady, isTrue);
      expect(auth.dbUser!.profileBadges, ['FOUNDER']);
      expect(libraryReads, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    } finally {
      auth.dispose();
      await session.events.close();
    }
  });
}
