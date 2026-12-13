import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/storage/account_guidance_store.dart';
import 'package:flixie_app/features/movies/presentation/watch_log_feedback.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import '../../support/film_guidance_fixture.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AccountGuidanceStore.resetSession();
  });
  for (final date in ['2026-04-03T12:00:00Z', null]) {
    testWidgets(
        'saved entry retains actual/unknown date $date, first sheet once then diary action',
        (t) async {
      final auth = GuidanceAuth();
      final entry = MovieWatchEntry(
          id: 'actual-entry',
          userId: auth.dbUser!.id,
          movieId: 348,
          removed: false,
          watchedAt: date,
          rating: 8,
          notes: 'Still holds up.',
          movie: guideAlien);
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
                body: TextButton(
                    onPressed: () => showWatchLogFeedback(context,
                        entry: entry, isCurrent: () => true),
                    child: const Text('Log result')))),
        GoRoute(
            path: '/profile/diary',
            builder: (_, __) => const Scaffold(body: Text('Full diary')))
      ]);
      addTearDown(() {
        router.dispose();
        auth.dispose();
      });
      await t.pumpWidget(guidanceApp(auth: auth, router: router));
      await t.tap(find.text('Log result'));
      await t.pumpAndSettle();
      expect(find.text('Added to your diary'), findsOneWidget);
      expect(find.text('8/10'), findsOneWidget);
      expect(find.text('Still holds up.'), findsOneWidget);
      if (date == null) {
        expect(find.text('Date not set'), findsOneWidget);
      } else {
        expect(find.textContaining('Apr'), findsOneWidget);
      }
      await t.tap(find.text('Done'));
      await t.pumpAndSettle();
      AccountGuidanceStore.resetSession();
      await t.tap(find.text('Log result'));
      await t.pumpAndSettle();
      expect(find.text('Added to your diary'), findsNothing);
      expect(find.text('Watch saved to your diary'), findsOneWidget);
      await t.tap(find.text('View diary'));
      await t.pumpAndSettle();
      expect(find.text('Full diary'), findsOneWidget);
    });
  }
  testWidgets(
      'an explicit follow-up does not consume the first-log introduction',
      (t) async {
    final auth = GuidanceAuth();
    var followUp = true;
    final entry = MovieWatchEntry(
        id: 'entry', userId: auth.dbUser!.id, movieId: 348, removed: false);
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
              body: TextButton(
                  onPressed: () => showWatchLogFeedback(context,
                      entry: entry,
                      isCurrent: () => true,
                      allowGuidance: !followUp),
                  child: const Text('Result'))))
    ]);
    addTearDown(() {
      router.dispose();
      auth.dispose();
    });
    await t.pumpWidget(guidanceApp(auth: auth, router: router));
    await t.tap(find.text('Result'));
    await t.pumpAndSettle();
    expect(find.text('Added to your diary'), findsNothing);
    followUp = false;
    await t.tap(find.text('Result'));
    await t.pumpAndSettle();
    expect(find.text('Added to your diary'), findsOneWidget);
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
  });
}
