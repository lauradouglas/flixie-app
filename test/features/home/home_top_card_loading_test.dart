import 'package:flixie_app/features/home/presentation/widgets/find_tonights_film_section.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:flixie_app/core/storage/movie_cache_service.dart';
import 'package:flixie_app/core/widgets/startup_projection.dart';
import 'package:flixie_app/features/home/data/continue_watching_store.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_skeleton.dart';
import 'continue_watching_summary_test.dart' show quickShow;
import 'support/startup_handoff_fixture.dart';

void main() {
  setUp(() => MovieCacheService().clearCache());
  for (final first in ['diary', 'TV', 'saved TV']) {
    testWidgets(
        'Home opens with ready $first while the other personal requests are pending',
        (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final diaryRead = Completer<http.Response>();
      final tvRead = Completer<http.Response>();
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
      // A different device may have logged E3 while this app was closed.
      final shows = [
        if (first == 'saved TV')
          {
            ...quickShow.toJson(),
            'watchedEpisodes': 3,
            'completionPercent': 30,
            'quickProgress': {
              ...quickShow.quickProgress!.toJson(),
              'seasonWatchedEpisodes': 3,
              'nextEpisode': {
                'id': 4,
                'seasonNumber': 1,
                'episodeNumber': 4,
                'airDate': '2020-01-08',
              },
            },
          }
        else
          quickShow.toJson(),
      ];
      if (first == 'diary') diaryRead.complete(f.response(diary));
      if (first == 'TV') tvRead.complete(f.response(shows));
      f.handleRequest = (request) {
        if (request.url.path.endsWith('/movie/watches')) {
          return diaryRead.future;
        }
        if (request.url.path.endsWith('/shows/continue-watching')) {
          return tvRead.future;
        }
        return null;
      };
      final top = find.byType(HomePersonalSection);
      Finder inTop(String text) =>
          find.descendant(of: top, matching: find.text(text));
      await f.install();
      try {
        if (first == 'saved TV') {
          await ContinueWatchingStore().write(
              f.session.identity.uid, [quickShow],
              isCurrent: () => true);
        }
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
        expect(tvRead.isCompleted, first == 'TV');
        expect(diaryRead.isCompleted, first == 'diary');
        expect(find.byType(HomePersonalSkeleton), findsNothing);
        expect(inTop(first == 'diary' ? 'Arrival' : 'The Newsroom'),
            findsOneWidget);
        expect(find.byType(StartupProjectionFrame), findsNothing,
            reason: 'A usable first card can release the launch cover');
        if (first == 'saved TV') {
          expect(inTop('Up next · S1 E3 (saved)'), findsOneWidget);
          expect(find.text('Watched S1 E3'), findsNothing);
          // Hold the list response for ten seconds from launch.
          await t.pump(const Duration(milliseconds: 7400));
          expect(inTop('Up next · S1 E3 (saved)'), findsOneWidget);
          expect(find.textContaining('Watched S1'), findsNothing);
          expect(find.text('I’ve watched more'), findsNothing);
        } else {
          await t.ensureVisible(
              inTop(first == 'TV' ? 'Watched S1 E3' : 'Open diary'));
          await t.pump();
          expect(
              find
                  .text(first == 'TV' ? 'Watched S1 E3' : 'Open diary')
                  .hitTestable(),
              findsOneWidget);
        }

        f.releasePlans();
        f.recommendationsGate!.complete();
        if (!tvRead.isCompleted) tvRead.complete(f.response(shows));
        if (!diaryRead.isCompleted) diaryRead.complete(f.response(diary));
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        expect(inTop('The Newsroom'), findsOneWidget);
        final freshCode = first == 'saved TV' ? 'S1 E4' : 'S1 E3';
        expect(inTop('Watched $freshCode'), findsOneWidget);
        expect(find.text('Up next · S1 E3 (saved)'), findsNothing);
        if (first == 'saved TV') {
          expect(find.text('Watched S1 E3'), findsNothing);
        }
        expect(inTop('Arrival'), findsNothing);
        expect(find.byKey(const ValueKey('home-diary-recent')), findsNothing);
        expect(find.byType(HomeDiaryAction), findsOneWidget);
        f.watchSoonGate!.complete();
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        expect(inTop('Watch soon'), findsOneWidget);
        expect(find.text('The Newsroom'), findsOneWidget);
        expect(find.byKey(const ValueKey('home-diary-recent')), findsNothing);
        expect(find.byType(HomeDiaryAction), findsOneWidget);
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
        if (!tvRead.isCompleted) tvRead.complete(f.response([]));
        if (!diaryRead.isCompleted) diaryRead.complete(f.response([]));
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
