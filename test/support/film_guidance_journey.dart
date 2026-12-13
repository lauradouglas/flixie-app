import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/storage/account_guidance_store.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_section.dart';
import 'package:flixie_app/features/movies/presentation/watch_log_feedback.dart';
import 'package:flixie_app/features/watchlist/presentation/watchlist_save_feedback.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'film_guidance_fixture.dart';

/// Offline native journey. Confirmed mutations are fictional and never use live accounts.
Future<void> filmGuidanceJourney(WidgetTester t) async {
  SharedPreferences.setMockInitialValues({});
  AccountGuidanceStore.resetSession();
  final auth = GuidanceAuth();
  final service = GuidanceSoonService();
  final soon = WatchSoonController(service: service)
    ..syncUser(auth.dbUser!.id, 0);
  MovieWatchEntry? entry;
  late final GoRouter router;
  router = GoRouter(routes: [
    GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
            appBar: AppBar(title: const Text('Fictional return journey')),
            body: SingleChildScrollView(
                child: Column(children: [
              TextButton(
                  onPressed: () => showWatchlistSaveFeedback(context,
                      owner: auth.dbUser!.id,
                      movie: guideAlien,
                      isCurrent: () => true),
                  child: const Text('Save Alien')),
              HomePersonalSection(
                  latestDiary: entry,
                  onLog: (_) async {
                    entry = MovieWatchEntry(
                        id: 'fictional-committed-log',
                        userId: auth.dbUser!.id,
                        movieId: 348,
                        movie: guideAlien,
                        removed: false,
                        watchedAt: DateTime.now().toIso8601String(),
                        rating: 8,
                        notes: 'Still holds up.');
                    soon.watchLogged(348);
                    router.refresh();
                    await showWatchLogFeedback(context,
                        entry: entry!, isCurrent: () => true);
                  }),
            ])))),
    GoRoute(
        path: '/profile/diary',
        builder: (_, __) => const Scaffold(body: Text('Your full diary')))
  ]);
  await t.pumpWidget(guidanceApp(auth: auth, router: router, soon: soon));
  await t.pumpAndSettle();
  await t.tap(find.text('Save Alien'));
  await t.pumpAndSettle();
  expect(find.text('Alien is in your watchlist'), findsOneWidget);
  expect(service.writes, 0);
  await t.ensureVisible(find.text('Add to Watch soon'));
  await t.tap(find.text('Add to Watch soon'));
  await t.pumpAndSettle();
  await t.ensureVisible(find.text('Done'));
  await t.tap(find.text('Done'));
  await t.pumpAndSettle();
  expect(find.text('You wanted to watch'), findsOneWidget);
  await t.tap(find.text('Save Alien'));
  await t.pumpAndSettle();
  expect(find.text('Alien saved to Watchlist'), findsOneWidget);
  expect(find.text('Alien is in your watchlist'), findsNothing);
  await t.ensureVisible(find.text('Log watch'));
  await t.tap(find.text('Log watch'));
  await t.pumpAndSettle();
  expect(find.text('Added to your diary'), findsOneWidget);
  expect(find.text('8/10'), findsWidgets);
  await t.ensureVisible(find.text('Done'));
  await t.tap(find.text('Done'));
  await t.pumpAndSettle();
  expect(find.text('Your film diary'), findsOneWidget);
  expect(soon.items, isEmpty);
  await t.ensureVisible(find.text('Open diary'));
  await t.tap(find.text('Open diary'));
  await t.pumpAndSettle();
  expect(find.text('Your full diary'), findsOneWidget);
  expect(service.writes, 1);
  expect(t.takeException(), isNull);
  await t.pumpWidget(const SizedBox.shrink());
  router.dispose();
  soon.dispose();
  auth.dispose();
}
