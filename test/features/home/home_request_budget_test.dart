import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';
import 'package:flixie_app/core/widgets/flixie_refresh.dart';
import 'package:flixie_app/features/authentication/data/setup_service.dart';
import 'package:flixie_app/features/home/data/home_watchlist_data_service.dart';
import 'package:flixie_app/features/home/presentation/widgets/compact_trending_carousel.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'support/startup_handoff_fixture.dart';

void main() {
  setUp(() => MovieCacheService().clearCache());

  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
  }

  testWidgets(
      'an iOS Home pull refreshes cards without loading offstage offers',
      (t) async {
    phone(t);
    final f = StartupHandoffFixture()
      ..hasWatchSoon = false
      ..availability = const HomeWatchlistDataService();
    const batch = '/users/me/home-watchlist-picks';
    final owner = f.session.identity.uid;
    await f.install();
    try {
      await t.pumpWidget(f.app(reduced: true));
      f.resolveSession();
      f.releaseLibrary();
      f.releaseTrending();
      f.releasePlans();
      for (var i = 0; i < 25; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(f.soon.items, isEmpty);
      f.requests.clear();
      f.hasWatchSoon = true;
      f.diaryEntries = [
        {
          'id': 'new-log',
          'userId': owner,
          'movieId': 13,
          'watchedAt': DateTime.now()
              .subtract(const Duration(hours: 1))
              .toIso8601String(),
          'movie': {'id': 13, 'title': 'Forrest Gump'},
        }
      ];
      f.watchSoonGate = Completer<void>();
      f.handleRequest = (r) {
        if (r.url.path == '/trending/movie/day') {
          return f.response([
            {'id': 329865, 'title': 'Arrival'}
          ]);
        }
        return null;
      };
      final gesture = await t.startGesture(const Offset(150, 180));
      await gesture.moveBy(const Offset(0, 45));
      await t.pump();
      await gesture.moveBy(const Offset(0, 350));
      await t.pump();
      await t.pump(const Duration(milliseconds: 30));
      expect(find.text('Release to refresh'), findsOneWidget);
      await gesture.up();
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(f.requests.where((r) => r.url.path == batch), isEmpty);
      expect(find.text('Refreshing…'), findsOneWidget);
      await t.ensureVisible(find.text('Forrest Gump'));
      await t.pump();
      expect(find.text('Forrest Gump').hitTestable(), findsOneWidget);
      final paths = f.requests.map((r) => r.url.path).toList();
      for (final suffix in [
        '/shows/continue-watching',
        '/movie/watches',
        '/watch-soon'
      ]) {
        final position = paths.indexWhere((p) => p.endsWith(suffix));
        expect(position, inInclusiveRange(0, paths.length - 1),
            reason: 'Refresh $suffix without offstage availability requests');
      }
      f.watchSoonGate!.complete();
      await t.pump();
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(f.soon.items.single.title, 'Alien');
      final trending = t.widget<CompactTrendingCarousel>(
          find.byType(CompactTrendingCarousel, skipOffstage: false));
      expect(trending.movies.single.name, 'Arrival');
      expect(find.text('Refreshing…'), findsNothing);
      expect(f.requests.where((r) => r.url.path == batch), isEmpty);
    } finally {
      await t.pumpWidget(const SizedBox());
      await f.dispose();
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets(
      'Home HTTP budget across startup, removing Alien and pull-to-refresh',
      (t) async {
    phone(t);
    final f = StartupHandoffFixture()
      ..personalisedPicks = true
      ..hasWatchSoon = false
      ..availability = const HomeWatchlistDataService();
    final owner = f.session.identity.uid;
    final saved = [
      for (var i = 0; i < 400; i++)
        WatchlistMovie(
            id: 'fixture-$i',
            userId: owner,
            movieId: 348 + i,
            movie: WatchlistMovieDetails(
                id: 348 + i, title: i == 0 ? 'Alien' : 'Film $i')),
    ];
    f.latestLibrary = (user) => user.copyWith(movieWatchlist: [...saved]);
    const batch = '/users/me/home-watchlist-picks';
    const progress = '/users/me/flixie-lists/home-progress';
    const seed = '/shows/70453/recommendations';
    const trending = '/trending/movie/day';
    const lists = '/curated-lists';
    f.handleRequest = (r) {
      final path = r.url.path;
      if (path == '/picks') return f.response({'items': [], 'hasMore': false});
      if (path == seed) {
        return f.response([
          {'id': 13, 'title': 'Fictional show', 'poster': null}
        ]);
      }
      if (path == lists) {
        return f.response({
          'companionChecked': true,
          'items': [
            {
              'id': 'active',
              'title': 'Active',
              'challengeStartsAt': '2020-01-01',
              'challengeEndsAt': '2099-02-02'
            },
            {
              'id': 'ended',
              'title': 'Ended',
              'challengeStartsAt': '2020-01-01',
              'challengeEndsAt': '2021-02-02'
            }
          ]
        });
      }
      if (path == progress) return f.response({'items': []});
      if (r.method == 'DELETE' && path.endsWith('/348')) {
        final removed = saved.removeAt(0);
        return f.response({...removed.toJson(), 'removed': true});
      }
      if (path == batch) {
        final data = jsonDecode(r.body) as Map;
        final ids = data['movieIds'] as List;
        return f.response({
          'userId': owner,
          'region': data['region'],
          'selectedProviders': [8],
          'items': [
            for (final id in ids)
              {
                'movieId': id,
                'offers': [
                  {
                    'id': 8,
                    'providerName': 'Fixture player',
                    'availabilityType': 'flatrate'
                  }
                ],
                'releases': []
              }
          ]
        });
      }
      return null;
    };
    await f.install();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
        SetupTasteStore.key(owner),
        jsonEncode([
          const SetupTitle(70453, 'Sharp Objects', null, isShow: true).toJson()
        ]));
    Future<void> settle() async {
      for (var i = 0; i < 25; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(t.takeException(), isNull);
    }

    void check(String phase, {required bool toggle, required bool cold}) {
      final paths = f.requests.map((r) => r.url.path).toList();
      debugPrint('Home HTTP $phase (${paths.length}): $paths');
      expect(
          paths.length,
          lessThanOrEqualTo(toggle
              ? 3
              : cold
                  ? 19
                  : 14));
      int count(String path) => paths.where((p) => p == path).length;
      if (toggle) {
        expect(
            paths,
            unorderedEquals([
              '/users/$owner/movie/watchlist/348',
              '/users/me/watch-soon',
            ]));
      }
      expect(count(batch), 0);
      expect(count(lists) + count(progress), 0);
      expect(count(seed), cold ? 1 : 0);
      final membership =
          f.requests.where((r) => r.url.path.endsWith('/watchlists'));
      for (final request in membership) {
        expect(request.url.queryParameters['membershipOnly'], 'true');
      }
      expect(count(trending), toggle ? 0 : 1);
      final tv = f.requests
          .where((r) => r.url.path.endsWith('/shows/continue-watching'));
      expect(tv.map((r) => r.url.queryParameters['limit']),
          toggle ? <String>[] : ['10']);
      expect(
          paths.where((p) =>
              p.startsWith('/shows/id/') ||
              p.endsWith('/regional-info') ||
              p.endsWith('/watch/providers')),
          isEmpty);
      f.requests.clear();
    }

    try {
      await t.pumpWidget(f.app(reduced: true));
      f.resolveSession();
      f.releaseLibrary();
      f.releaseTrending();
      f.releasePlans();
      await settle();
      check('cold', toggle: false, cold: true);
      final tab = find.byKey(const ValueKey('home-discovery-trending'));
      await t.ensureVisible(tab);
      await t.tap(tab);
      await settle();
      final remove = find.byKey(const ValueKey('home-pick-save-348'));
      await t.ensureVisible(remove);
      final before = f.libraryReads;
      expect(before, 0, reason: 'Cold Home uses only the saved preview');
      expect(f.auth.dbUser!.movieWatchlist, isNull);
      await t.tap(remove);
      await settle();
      expect(f.auth.dbUser!.isMovieInWatchlist(348), isFalse);
      expect(f.libraryReads, before);
      check('toggle', toggle: true, cold: false);
      final refresh =
          t.widget<FlixieRefresh>(find.byType(FlixieRefresh).first).onRefresh();
      await settle();
      await refresh;
      check('pull', toggle: false, cold: false);
    } finally {
      await t.pumpWidget(const SizedBox());
      await f.dispose();
    }
  });
}
