import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:flixie_app/core/storage/movie_cache_service.dart';
import 'package:flixie_app/core/widgets/startup_projection.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_skeleton.dart';
import 'continue_watching_summary_test.dart' show quickShow;
import 'support/startup_handoff_fixture.dart';

void main() {
  setUp(() => MovieCacheService().clearCache());
  for (final tvFirst in [false, true]) {
    testWidgets(
        'Home opens with ready ${tvFirst ? "TV" : "diary"} while the other personal requests are pending',
        (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final slow = Completer<http.Response>();
      final f = StartupHandoffFixture()
        ..personalisedPicks = true
        ..recommendationsGate = Completer<void>()
        ..watchSoonGate = Completer<void>();
      final diary = [
        {
          'id': 'last-watch',
          'userId': f.session.identity.uid,
          'movieId': 329865,
          'removed': false,
          'watchedAt': DateTime.now()
              .subtract(const Duration(hours: 1))
              .toIso8601String(),
          'movie': {'id': 329865, 'title': 'Arrival'},
        }
      ];
      final shows = [quickShow.toJson()];
      f.handleRequest = (request) {
        if (request.url.path.endsWith('/movie/watches')) {
          if (tvFirst) return slow.future;
          return f.response(diary);
        }
        if (request.url.path.endsWith('/shows/continue-watching')) {
          if (!tvFirst) return slow.future;
          return f.response(shows);
        }
        return null;
      };
      final top = find.byType(HomePersonalSection);
      Finder inTop(String text) =>
          find.descendant(of: top, matching: find.text(text));
      await f.install();
      try {
        await t.pumpWidget(f.app(projection: true));
        await t.pump();
        f.resolveSession();
        f.releaseLibrary();
        f.releaseTrending();
        // Check after the two-second intro but before the four-second deadline.
        // Trending is ready. Plans and the inactive For You tab are still held.
        for (var i = 0; i < 26; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        expect(f.plansGate.isCompleted, isFalse);
        expect(f.recommendationsGate!.isCompleted, isFalse);
        expect(f.soon.loaded, isFalse);
        expect(slow.isCompleted, isFalse);
        expect(find.byType(HomePersonalSkeleton), findsNothing);
        expect(inTop(tvFirst ? 'The Newsroom' : 'Arrival'), findsOneWidget);
        expect(find.byType(StartupProjectionFrame), findsNothing,
            reason: 'A usable first card can release the launch cover');
        expect(
            find.text(tvFirst ? 'Watched S1 E3' : 'Open diary').hitTestable(),
            findsOneWidget);

        f.releasePlans();
        f.recommendationsGate!.complete();
        slow.complete(f.response(tvFirst ? diary : shows));
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        expect(inTop('The Newsroom'), findsOneWidget);
        expect(inTop('Arrival'), findsNothing);
        expect(find.byKey(const ValueKey('home-diary-recent')), findsOneWidget);
        f.watchSoonGate!.complete();
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        expect(inTop('You wanted to watch'), findsOneWidget);
        expect(find.text('The Newsroom'), findsOneWidget);
        expect(find.byKey(const ValueKey('home-diary-recent')), findsOneWidget);
        for (final path in [
          '/movie/watches',
          '/shows/continue-watching',
          '/watch-soon'
        ]) {
          expect(
              f.requests.where((r) => r.url.path.endsWith(path)), hasLength(1));
        }
        expect(t.takeException(), isNull);
      } finally {
        if (!slow.isCompleted) slow.complete(f.response([]));
        if (!f.recommendationsGate!.isCompleted) {
          f.recommendationsGate!.complete();
        }
        await t.pumpWidget(const SizedBox.shrink());
        await f.dispose();
        await t.pump();
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  }
}
