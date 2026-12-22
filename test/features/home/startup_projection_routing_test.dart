import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';
import 'package:flixie_app/core/widgets/startup_projection.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_for_you_carousel.dart';
import 'support/startup_handoff_fixture.dart';

void main() {
  // Each device variant simulates a cold start with Trending held at the API.
  setUp(() => MovieCacheService().clearCache());

  for (final size in [const Size(430, 932), const Size(834, 1194)]) {
    testWidgets('projection to Home retains held discovery sources at $size',
        (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final f = StartupHandoffFixture()
        ..personalisedPicks = true
        ..recommendationsGate = Completer<void>();
      await f.install();
      try {
        await t.pumpWidget(f.app(projection: true));
        await t.pump();
        f.resolveSession();
        await t.pump(const Duration(seconds: 2));
        await t.pump();
        await t.pump(const Duration(milliseconds: 200));
        await t.pump(const Duration(milliseconds: 400));
        expect(f.requests.where((r) => r.url.path == '/trending/movie/day'),
            hasLength(1));
        expect(find.byType(StartupProjectionFrame), findsOneWidget,
            reason: 'Unready first-viewport data keeps the loading cover');
        expect(f.libraryReads, 1,
            reason: 'Requests already run behind the loading cover');
        await t.pump(const Duration(milliseconds: 1400));
        await t.pump();
        await t.pump(const Duration(milliseconds: 200));
        expect(find.byType(StartupProjectionFrame), findsNothing);
        expect(
            find.descendant(
                of: find.byType(AppBar),
                matching: find.byType(StartupWordmark)),
            findsOneWidget);
        expect(f.trendingGate.isCompleted, false);
        expect(f.plansGate.isCompleted, false);
        expect(f.libraryReads, 1);
        await t
            .ensureVisible(find.byKey(const ValueKey('home-discovery-forYou')));
        await t.pump();
        expect(
            find.byKey(const ValueKey('home-discovery-forYou')).hitTestable(),
            findsOneWidget);
        await t.tap(find.byKey(const ValueKey('home-discovery-forYou')));
        await t.pump();
        expect(find.byType(HomeForYouCarousel), findsOneWidget);
        expect(
            t
                .widget<HomeForYouCarousel>(find.byType(HomeForYouCarousel))
                .loading,
            true);
        f.releaseLibrary();
        f.releaseTrending();
        f.recommendationsGate!.complete();
        f.releasePlans();
        for (var i = 0; i < 12; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        expect(
            t
                .widget<HomeForYouCarousel>(find.byType(HomeForYouCarousel))
                .loading,
            false);
        expect(find.text('Couldn’t refresh all plans.'), findsNothing);
        expect(find.text('Some Home sections couldn’t refresh.'), findsNothing);
        f.router.go('/search');
        await t.pump(const Duration(milliseconds: 350));
        f.router.go('/');
        await t.pump(const Duration(milliseconds: 700));
        expect(find.byType(StartupProjectionFrame), findsNothing);
        expect(t.takeException(), isNull);
      } finally {
        if (!f.recommendationsGate!.isCompleted) {
          f.recommendationsGate!.complete();
        }
        f.releaseLibrary();
        f.releaseTrending();
        f.releasePlans();
        await t.pumpWidget(const SizedBox());
        await f.dispose();
        await t.pump();
      }
    },
        variant: const TargetPlatformVariant(
            {TargetPlatform.iOS, TargetPlatform.android}));
  }

  testWidgets(
      'ready first-viewport data releases without full-library hydration',
      (t) async {
    final f = StartupHandoffFixture()
      ..personalisedPicks = true
      ..recommendationsGate = Completer<void>();
    await f.install();
    try {
      await t.pumpWidget(f.app(projection: true));
      await t.pump();
      f.resolveSession();
      await t.pump(const Duration(milliseconds: 1800));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.byType(StartupProjectionFrame), findsOneWidget);
      f.releaseTrending();
      f.recommendationsGate!.complete();
      f.releasePlans();
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 80));
      }
      expect(find.byType(StartupProjectionFrame), findsNothing,
          reason: 'Prepared first content releases before the four-second cap');
      expect(f.libraryGate.isCompleted, isFalse);
      expect(
          t.widget<HomeForYouCarousel>(find.byType(HomeForYouCarousel)).loading,
          isFalse);
      expect(t.takeException(), isNull);
    } finally {
      if (!f.recommendationsGate!.isCompleted) {
        f.recommendationsGate!.complete();
      }
      f.releaseLibrary();
      f.releaseTrending();
      f.releasePlans();
      await t.pumpWidget(const SizedBox());
      await f.dispose();
      await t.pump();
    }
  });
}
