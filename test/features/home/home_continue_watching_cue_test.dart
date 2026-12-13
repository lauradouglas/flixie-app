import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/features/home/data/home_continue_watching_data_service.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_section.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import '../../support/film_guidance_fixture.dart';
import 'support/home_episode_fixture.dart';

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets('Watch soon then confirmed TV then diary at $scale', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final auth = GuidanceAuth();
      final service = GuidanceSoonService()..rows = [guideAlien];
      final soon = WatchSoonController(service: service)
        ..syncUser(auth.dbUser!.id, 0);
      const show = ContinueWatchingShow(
          showId: 15621,
          name: 'The Newsroom',
          watchedEpisodes: 2,
          totalEpisodes: 25,
          completionPercent: 8,
          lastWatchedEpisode:
              ContinueWatchingEpisode(seasonNumber: 1, episodeNumber: 2));
      final progress = ValueNotifier<List<ContinueWatchingShow>>([show]);
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
                body: SingleChildScrollView(
                    child: ValueListenableBuilder(
                        valueListenable: progress,
                        builder: (context, shows, child) => HomePersonalSection(
                            continueWatching: shows,
                            onRemoveContinue: (_) => progress.value = [],
                            onContinue: (s) =>
                                context.push('/shows/${s.showId}'),
                            onLog: (_) {},
                            latestDiary: MovieWatchEntry(
                                id: 'log',
                                userId: auth.dbUser!.id,
                                movieId: 348,
                                movie: guideAlien,
                                removed: false,
                                watchedAt: '2026-04-03')))))),
        GoRoute(
            path: '/shows/:id',
            builder: (_, state) =>
                Scaffold(body: Text('Progress ${state.pathParameters['id']}')))
      ]);
      addTearDown(() {
        router.dispose();
        auth.dispose();
        soon.dispose();
        progress.dispose();
      });
      await t.pumpWidget(Provider<HomeContinueWatchingDataService>(
          create: (_) => HomeEpisodeServiceFixture()..failLoad = true,
          child: guidanceApp(
              auth: auth, router: router, soon: soon, textScale: scale)));
      await t.pumpAndSettle();
      expect(find.text('You wanted to watch'), findsOneWidget);
      final savedCard = t.widget<DecoratedBox>(
          find.byKey(const ValueKey('watch-soon-card-348')));
      expect(
          (savedCard.decoration as BoxDecoration).color, FlixieColors.surface);
      expect(find.text('The Newsroom'), findsNothing);
      service.rows = [];
      await soon.refresh();
      await t.pumpAndSettle();
      expect(find.text('Last watched · S1 E2'), findsOneWidget);
      expect(find.text('Your film diary'), findsNothing);
      expect(find.textContaining('Next episode'), findsNothing);
      await t.ensureVisible(find.text('Manage episodes'));
      await t.tap(find.text('Manage episodes'));
      await t.pumpAndSettle();
      expect(find.text('Progress 15621'), findsOneWidget);
      router.pop();
      await t.pumpAndSettle();
      await t.ensureVisible(find.byTooltip('Continue Watching options'));
      await t.tap(find.byTooltip('Continue Watching options'));
      await t.pumpAndSettle();
      await t.tap(find.text('Remove from Continue Watching'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Remove'));
      await t.tap(find.text('Remove'));
      await t.pumpAndSettle();
      expect(find.text('Your film diary'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
