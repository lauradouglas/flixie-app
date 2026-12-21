import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/widgets/flixie_refresh.dart';
import 'package:flixie_app/features/authentication/data/setup_service.dart';
import 'package:flixie_app/features/home/data/home_watchlist_data_service.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'support/startup_handoff_fixture.dart';

void main() {
  testWidgets(
      'Home HTTP budget across startup, removing Alien and pull-to-refresh',
      (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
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
              batch
            ]));
      }
      expect(count(batch), 1);
      final request = f.requests.singleWhere((r) => r.url.path == batch);
      expect(request.method, 'POST');
      expect(jsonDecode(request.body)['movieIds'], hasLength(24));
      expect(count(lists) + count(progress), toggle ? 0 : 2);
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
      final remove = find.byTooltip('Remove Alien from watchlist');
      await t.ensureVisible(remove);
      final before = f.libraryReads;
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
