import 'dart:async';
import 'dart:convert';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/watchlist_widget_sync.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/profile/presentation/widgets/avatar_border_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth_recovery_test.dart' show Prefetch, libraryProfile, profile;
import '../../home_startup_recovery_test.dart' show Session;
import '../../support/api_fixture.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
      'launch, resume and changing a border do not fetch 600 saved titles',
      (t) async {
    final session = Session();
    final owner = session.identity.uid;
    final titles = List.generate(
        600,
        (i) => {
              'userId': owner,
              'id': 'saved-$i',
              'movieId': 348 + i,
              'movie': {'id': 348 + i, 'title': i == 0 ? 'Alien' : 'Film $i'},
            });
    final identity = {
      ...profile(owner).toJson(),
      'profileBadges': ['FOUNDER'],
    };
    final full = jsonEncode(
        {...libraryProfile(owner).toJson(), 'movieWatchlist': titles});
    final requests = <String>[];
    final bytes = <int>[];
    useApiFixture(MockClient((request) async {
      final params = request.url.queryParameters;
      final border = request.url.path.endsWith('/avatar-border');
      requests.add(border
          ? 'border'
          : params['profileOnly'] == 'true'
              ? 'profile'
              : 'full');
      if (border) {
        expect(request.method, 'PATCH');
        expect(jsonDecode(request.body), {'border': 'NONE'});
      }
      final data = border
          ? jsonEncode({
              'profileBadges': ['FOUNDER', 'FRAME:NONE']
            })
          : params['profileOnly'] == 'true'
              ? jsonEncode({
                  ...identity,
                  'savedPreview': {
                    'movies': titles.take(25).toList(),
                    'shows': []
                  }
                })
              : full;
      bytes.add(utf8.encode(data).length);
      return http.Response(data, 200);
    }));
    final auth = AuthProvider(session, MovieService(),
        prefetchAfterAuth: false,
        prefetchCoordinator: Prefetch(),
        termsStatusLoader: () async => true);
    addTearDown(() async {
      auth.dispose();
      await session.events.close();
    });
    session.events.add(session.identity);
    await t.pumpWidget(ChangeNotifierProvider.value(
        value: auth,
        child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
                body: Builder(
                    builder: (context) => TextButton(
                        onPressed: () => showAvatarBorderPicker(context),
                        child: const Text('Change border')))))));
    await t.pumpAndSettle();
    expect(auth.libraryReady, false);
    expect(auth.dbUser!.movieWatchlist, isNull);
    expect(watchlistWidgetItems(auth.dbUser).first['title'], 'Alien');
    await auth.handleAppResumed(force: true);
    await t.pumpAndSettle();
    await t.tap(find.text('Change border'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('No border'));
    await t.tap(find.text('No border'));
    await t.pump();
    await t.ensureVisible(find.text('Save border'));
    await t.tap(find.text('Save border'));
    await t.pumpAndSettle();
    expect(auth.dbUser!.profileBadges, ['FOUNDER', 'FRAME:NONE']);
    expect(requests, ['profile', 'profile', 'border']);
    expect(bytes.every((size) => size < full.length ~/ 10), isTrue);
    debugPrint(
        'LIBRARY_PROFILE response bytes cold=${bytes[0]} resume=${bytes[1]} border=${bytes[2]} full=${full.length}');
    auth.didChangeAppLifecycleState(AppLifecycleState.paused);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'same revision retains collections, changed revision refreshes once',
      (t) async {
    final session = Session();
    var revision = '1', reads = 0;
    final auth = AuthProvider(session, MovieService(),
        prefetchAfterAuth: false,
        prefetchCoordinator: Prefetch(),
        termsStatusLoader: () async => true,
        startupProfileLoader: (id) async =>
            profile(id).copyWith(libraryRevision: revision),
        profileLoader: (id) async {
          reads++;
          return libraryProfile(id)
              .copyWith(libraryRevision: revision, favoriteGenres: [revision]);
        });
    addTearDown(() async {
      auth.dispose();
      await session.events.close();
    });
    session.events.add(session.identity);
    await t.pumpAndSettle();
    expect(await auth.ensureLibraryLoaded(), true);
    final loaded = auth.dbUser!.favoriteGenres;
    await auth.handleAppResumed(force: true);
    expect(auth.dbUser!.favoriteGenres, same(loaded));
    expect(reads, 1);
    revision = '2';
    await Future.wait([
      auth.handleAppResumed(force: true),
      auth.handleAppResumed(force: true)
    ]);
    expect(reads, 2);
    expect(auth.dbUser!.favoriteGenres, ['2']);
    await auth.handleAppResumed(force: true);
    expect(reads, 2);
    auth.didChangeAppLifecycleState(AppLifecycleState.paused);
  });

  testWidgets(
      'a profile edit and social activity do not restart a pending library read',
      (t) async {
    final session = Session();
    final gate = Completer<void>();
    var reads = 0;
    final auth = AuthProvider(session, MovieService(),
        prefetchAfterAuth: false,
        termsStatusLoader: () async => true,
        startupProfileLoader: (id) async => profile(id),
        profileLoader: (id) async {
          reads++;
          await gate.future;
          return libraryProfile(id);
        });
    addTearDown(() async {
      auth.dispose();
      await session.events.close();
    });
    session.events.add(session.identity);
    await t.pumpAndSettle();
    final loading = auth.ensureLibraryLoaded();
    auth.updateCachedUser(auth.dbUser!.copyWith(bio: 'New bio'));
    auth.markChanged(ActivityArea.social);
    gate.complete();
    expect(await loading, true);
    expect(auth.dbUser!.bio, 'New bio');
    expect(reads, 1);
  });
}
