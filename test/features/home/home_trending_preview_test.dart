import 'package:cached_network_image/cached_network_image.dart';
import 'package:flixie_app/features/home/presentation/widgets/recommendations_loading_card.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';
import 'package:flixie_app/features/home/data/home_trending_store.dart';
import 'package:flixie_app/features/home/presentation/widgets/compact_trending_carousel.dart';
import 'package:flixie_app/models/movie_short.dart';
import '../../auth_recovery_test.dart' show profile;
import 'support/startup_handoff_fixture.dart';

void main() {
  setUp(() => MovieCacheService().clearCache());
  const endpoint = '/trending/movie/day';
  const cached = MovieShort(
      id: 13,
      name: 'The Odyssey',
      poster: '/poster.jpg',
      backdropPath: '/the-odyssey.jpg',
      runtime: 173,
      genres: ['Action'],
      previouslyWatched: true,
      recommendationReasons: ['private']);
  final owner = profile('home-startup-fixture');
  final scope = HomeTrendingStore.scope(owner);

  test('only public fields for the same viewer and market survive a restart',
      () async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime.utc(2026, 12, 24);
    await HomeTrendingStore.write(scope, [cached],
        isCurrent: () => true, now: now);
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getKeys().single;
    expect(prefs.getString(key), isNot(contains('private')));
    expect(prefs.getString(key), isNot(contains(owner.id)));
    final restored = (await HomeTrendingStore.read(scope, now: now))!.single;
    expect(restored.poster, cached.poster);
    expect(restored.backdropPath, cached.backdropPath);
    expect(restored.runtime, cached.runtime);
    expect(restored.genres, cached.genres);
    expect(restored.previouslyWatched, isFalse);
    expect(
        await HomeTrendingStore.read(HomeTrendingStore.scope(profile('other')),
            now: now),
        isNull);
    expect(
        await HomeTrendingStore.read(
            HomeTrendingStore.scope(owner.copyWith(countryId: 2)),
            now: now),
        isNull);
    expect(
        await HomeTrendingStore.read(scope,
            now: now.add(const Duration(days: 1))),
        isNull);
    await HomeTrendingStore.write(scope, [], isCurrent: () => false);
    expect(await HomeTrendingStore.read(scope, now: now), isNotNull);
    await prefs.setString(key, 'broken');
    expect(await HomeTrendingStore.read(scope, now: now), isNull);
  });

  Future<void> open(WidgetTester t, StartupHandoffFixture f) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(f.app(reduced: true));
    f.resolveSession();
    f.releaseLibrary();
    f.releasePlans();
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    final tab = find.byKey(const ValueKey('home-discovery-trending'));
    await t.ensureVisible(tab);
    await t.pump();
    await t.tap(tab);
    await t.pump();
    expect(find.byType(RecommendationsLoadingCard), findsNothing);
  }

  CompactTrendingCarousel carousel(WidgetTester t) =>
      t.widget(find.byType(CompactTrendingCarousel));

  testWidgets(
      'cold Trending shows ranked titles while trailers are held and merges by ID',
      (t) async {
    final f = StartupHandoffFixture();
    final full = Completer<http.Response>();
    f.handleRequest = (r) {
      if (r.url.path != endpoint) return null;
      if (r.url.queryParameters['preview'] == 'true') {
        return f.response({
          'items': [
            {...f.films.first, 'backdropPath': '/alien.jpg'},
            ...f.films.skip(1)
          ],
          'detailsPending': true
        });
      }
      return full.future;
    };
    await f.install();
    try {
      await open(t, f);
      expect(full.isCompleted, isFalse);
      expect(carousel(t).movies.first.backdropPath, '/alien.jpg');
      expect(carousel(t).cinematic, isTrue);
      expect(find.text('No. 1 today'), findsOneWidget);
      expect(
          find.byWidgetPredicate((w) =>
              w is CachedNetworkImage &&
              w.imageUrl.endsWith('/w780/alien.jpg') &&
              w.fit == BoxFit.cover),
          findsOneWidget);
      final cards = find.byType(CompactTrendingCarousel);
      expect(find.descendant(of: cards, matching: find.text('Alien')),
          findsWidgets);
      expect(find.byTooltip('Options for Alien'), findsWidgets);
      expect(find.byTooltip('Trailer for Alien'), findsNothing);
      expect(
          f.requests
              .where((r) => r.url.path == endpoint)
              .map((r) => r.url.query),
          ['preview=true', '']);
      full.complete(f.response([
        {'id': 20, 'name': 'Different title'},
        {...f.films[1], 'voteAverage': 6.1, 'backdropPath': '/second.jpg'},
        {
          ...f.films.first,
          'name': 'Changed title',
          'backdropPath': '/old.jpg',
          'runtime': 117,
          'genres': ['Horror'],
          'voteAverage': 8.5,
          'trailer': {'key': 'fixture'}
        }
      ]));
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 80));
      }
      final movies = carousel(t).movies;
      expect(movies.map((m) => m.id), f.films.map((m) => m['id']));
      expect(movies.first.name, 'Alien');
      expect(movies.first.backdropPath, '/alien.jpg');
      expect(movies.first.runtime, 117);
      expect(movies.first.genres, ['Horror']);
      expect(movies[1].backdropPath, '/second.jpg');
      expect(movies.first.voteAverage, 8.5);
      expect(movies[1].voteAverage, 6.1);
      expect(movies.first.trailer?.key, 'fixture');
      final second = find.bySemanticsLabel('Show Past Lives, 2 of 4');
      await t.ensureVisible(second);
      await t.tap(second);
      await t.pump(const Duration(milliseconds: 350));
      await t.pump();
      expect(find.text('No. 2 today'), findsOneWidget);
      expect(
          find.byWidgetPredicate((w) =>
              w is CachedNetworkImage &&
              w.imageUrl.endsWith('/w780/second.jpg') &&
              w.fit == BoxFit.cover),
          findsOneWidget);
      expect(
          find.byKey(const ValueKey('home-pick-save-666277')), findsOneWidget);
      expect(t.takeException(), isNull);
    } finally {
      if (!full.isCompleted) full.complete(f.response([]));
      await t.pumpWidget(const SizedBox());
      await f.dispose();
    }
  });

  for (final legacy in [true, false]) {
    testWidgets(
        'cached Trending is usable during one refresh (legacy array: $legacy)',
        (t) async {
      final f = StartupHandoffFixture();
      await f.install();
      try {
        await HomeTrendingStore.write(
            scope, const [MovieShort(id: 13, name: 'The Odyssey')],
            isCurrent: () => true);
        await open(t, f);
        expect(f.trendingGate.isCompleted, isFalse);
        expect(carousel(t).movies.single.name, 'The Odyssey');
        f.trendingGate.complete(f.response(
            legacy ? f.films : {'items': f.films, 'detailsPending': false}));
        for (var i = 0; i < 5; i++) {
          await t.pump(const Duration(milliseconds: 80));
        }
        expect(carousel(t).movies.first.name, 'Alien');
        expect(f.requests.where((r) => r.url.path == endpoint), hasLength(1));
        expect(t.takeException(), isNull);
      } finally {
        f.releaseTrending();
        await t.pumpWidget(const SizedBox());
        await f.dispose();
      }
    });
  }
}
