import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/features/home/data/home_continue_watching_data_service.dart';
import 'package:flixie_app/features/home/presentation/widgets/continue_watching_carousel.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_continue_watching_cue.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_section.dart';
import 'support/home_episode_fixture.dart';
import 'support/startup_handoff_fixture.dart';
import 'continue_watching_summary_test.dart' show quickShow, CountingEpisodes;

const _shows = [
  {
    'showId': 157239,
    'name': 'Alien: Earth',
    'watchedEpisodes': 1,
    'totalEpisodes': 8,
    'completionPercent': 12,
  },
  {
    'showId': 15621,
    'name': 'The Newsroom',
    'watchedEpisodes': 6,
    'totalEpisodes': 10,
    'completionPercent': 60,
  },
];

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
        'late film priority preserves save and Undo with reduced motion $reduced',
        (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final f = StartupHandoffFixture()
        ..watchSoonGate = Completer<void>()
        ..continuingShows = [quickShow.toJson()];
      final episodes = CountingEpisodes()..writeGate = Completer<void>();
      await f.install();
      try {
        await t.pumpWidget(Provider<HomeContinueWatchingDataService>.value(
            value: episodes, child: f.app(reduced: reduced)));
        f.resolveSession();
        f.releaseTrending();
        f.releasePlans();
        for (var i = 0; i < 8; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        expect(f.libraryGate.isCompleted, isFalse);
        expect(f.soon.loaded, isFalse);
        expect(find.text('The Newsroom'), findsOneWidget);
        expect(episodes.reads, 0);
        final card = find.byType(HomeContinueWatchingCue);
        final original = t.element(card);
        expect(
            find.descendant(
                of: find.byType(HomePersonalSection), matching: card),
            findsOneWidget);
        await Scrollable.ensureVisible(t.element(find.text('Watched S1 E3')),
            alignment: .5);
        await t.pump(const Duration(milliseconds: 300));
        expect(find.text('Watched S1 E3').hitTestable(), findsOneWidget);
        await t.tap(find.text('Watched S1 E3').hitTestable());
        await t.pump();
        await t.pump(const Duration(milliseconds: 100));
        expect(episodes.writes, [3]);

        f.watchSoonGate!.complete();
        await t.pump();
        await t.pump(const Duration(milliseconds: 100));
        expect(find.text('Watch soon'), findsOneWidget);
        expect(find.byType(ContinueWatchingCarousel), findsOneWidget);
        expect(card, findsOneWidget);
        expect(t.element(card), same(original));
        expect(
            find.descendant(
                of: find.byType(HomePersonalSection), matching: card),
            findsNothing);

        episodes.writeGate!.complete();
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
        expect(find.text('Episode logged'), findsOneWidget);
        expect(find.text('Undo'), findsOneWidget);
        expect(episodes.writes, [3]);
        await t.tap(find.text('Undo'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
        expect(episodes.undone?.revisions.keys, [3]);
        expect(episodes.show.episodes.singleWhere((e) => e.id == 3).watched,
            isFalse);
        expect(t.takeException(), isNull);
      } finally {
        if (!episodes.writeGate!.isCompleted) episodes.writeGate!.complete();
        await t.pumpWidget(const SizedBox.shrink());
        await f.dispose();
        await t.pump();
      }
    });
  }

  testWidgets('logout clears ready TV and rejects a late priority reply',
      (t) async {
    final f = StartupHandoffFixture()
      ..watchSoonGate = Completer<void>()
      ..continuingShows = [quickShow.toJson()];
    await f.install();
    try {
      await t.pumpWidget(Provider<HomeContinueWatchingDataService>(
          create: (_) => CountingEpisodes(), child: f.app(reduced: true)));
      f.resolveSession();
      f.releaseLibrary();
      f.releaseTrending();
      f.releasePlans();
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('The Newsroom'), findsOneWidget);
      f.session.events.add(null);
      await t.pump();
      await t.pump(const Duration(milliseconds: 200));
      expect(find.byType(HomeContinueWatchingCue), findsNothing);
      f.watchSoonGate!.complete();
      await t.pump();
      await t.pump(const Duration(milliseconds: 200));
      expect(find.byType(HomeContinueWatchingCue), findsNothing);
      expect(find.text('Watch soon'), findsNothing);
      expect(t.takeException(), isNull);
    } finally {
      await t.pumpWidget(const SizedBox.shrink());
      await f.dispose();
      await t.pump();
    }
  });

  for (final size in [const Size(320, 568), const Size(834, 1194)]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('one progress section survives priority changes $size/$scale',
          (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final f = StartupHandoffFixture()
          ..hasWatchSoon = false
          ..continuingShows = _shows;
        await f.install();
        try {
          await t.pumpWidget(Provider<HomeContinueWatchingDataService>(
              create: (_) => HomeEpisodeServiceFixture()..failLoad = true,
              child: f.app(textScale: scale, reduced: true)));
          f.resolveSession();
          f.releaseLibrary();
          f.releaseTrending();
          f.releasePlans();
          for (var i = 0; i < 25; i++) {
            await t.pump(const Duration(milliseconds: 100));
          }

          final top = find.byType(HomePersonalSection);
          final rail = find.byType(ContinueWatchingCarousel);
          expect(rail, findsOneWidget);
          expect(find.descendant(of: top, matching: rail), findsOneWidget);
          expect(find.byType(HomeContinueWatchingCue), findsOneWidget);
          expect(find.text('Continue Watching'), findsNothing);
          expect(find.text('Continue watching'), findsOneWidget);
          expect(find.text('The Newsroom'), findsNothing);

          // The second show remains accessible from the single top section.
          final more = find.byKey(const ValueKey('continue-watching-all'));
          await t.ensureVisible(more);
          await t.pumpAndSettle();
          await t.tap(more);
          await t.pumpAndSettle();
          final sheet = find.byType(BottomSheet);
          final newsroom =
              find.descendant(of: sheet, matching: find.text('The Newsroom'));
          await t.scrollUntilVisible(newsroom, 240,
              scrollable: find
                  .descendant(of: sheet, matching: find.byType(Scrollable))
                  .last,
              maxScrolls: 15);
          expect(newsroom, findsOneWidget);
          Navigator.of(t.element(sheet)).pop();
          await t.pumpAndSettle();

          // A film priority takes the top slot; progress then lives lower down.
          f.hasWatchSoon = true;
          await f.soon.refresh();
          await t.pumpAndSettle();
          expect(find.text('Watch soon'), findsOneWidget);
          expect(find.descendant(of: top, matching: rail), findsNothing);
          expect(rail, findsOneWidget);
          expect(find.byType(HomeContinueWatchingCue), findsNWidgets(2));
          expect(find.text('Continue Watching'), findsOneWidget);

          // Removing the priority moves progress back up and removes the lower rail.
          f.hasWatchSoon = false;
          await f.soon.refresh();
          await t.pumpAndSettle();
          expect(rail, findsOneWidget);
          expect(find.descendant(of: top, matching: rail), findsOneWidget);
          expect(find.byType(HomeContinueWatchingCue), findsOneWidget);
          expect(find.text('Continue Watching'), findsNothing);
          expect(t.takeException(), isNull);
        } finally {
          await t.pumpWidget(const SizedBox());
          await f.dispose();
          await t.pump();
        }
      });
    }
  }
}
