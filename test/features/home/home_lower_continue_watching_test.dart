import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/home/data/home_continue_watching_data_service.dart';
import 'package:flixie_app/features/home/models/home_episode_progress.dart';
import 'package:flixie_app/features/home/presentation/widgets/continue_watching_carousel.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_continue_watching_cue.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'package:flixie_app/models/show.dart';
import '../../support/film_guidance_fixture.dart';

class _Shows extends HomeContinueWatchingDataService {
  final loads = <int>[];
  @override
  Future<HomeEpisodeSnapshot> load(String owner, int id) async {
    loads.add(id);
    return HomeEpisodeSnapshot(
        TvShow(id: id, name: 'Show $id', episodes: [
          for (var i = 1; i <= 6; i++)
            TvEpisode(
                id: id * 100 + i,
                name: 'Hidden fixture episode $i',
                seasonNumber: 1,
                episodeNumber: i,
                airDate: '2020-01-01',
                watched: i < 3)
        ]),
        supportsQuickActions: true);
  }
}

void main() {
  testWidgets(
      'lower rail bounds reads and gives remaining shows the same controls',
      (t) async {
    final auth = GuidanceAuth(), service = _Shows();
    addTearDown(auth.dispose);
    final shows = [
      for (var i = 100; i < 106; i++)
        ContinueWatchingShow(
            showId: i,
            name: 'Show $i',
            watchedEpisodes: 2,
            totalEpisodes: 6,
            completionPercent: 33)
    ];
    await t.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          Provider<HomeContinueWatchingDataService>.value(value: service)
        ],
        child: MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
                    child: ContinueWatchingCarousel(
                        heading: 'Continue Watching',
                        shows: shows,
                        onTap: (_) {},
                        onRemove: (_) {}))))));
    await t.pumpAndSettle();
    expect(service.loads.toSet(), {100, 101, 102});
    expect(find.byType(HomeContinueWatchingCue), findsNWidgets(3));
    await t.ensureVisible(find.byKey(const ValueKey('continue-watching-all')));
    await t.tap(find.byKey(const ValueKey('continue-watching-all')));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Show 105'), 250,
        scrollable: find.descendant(
            of: find.byType(ListView), matching: find.byType(Scrollable)));
    await t.pumpAndSettle();
    expect(service.loads, contains(105));
    final sheet = find.byType(BottomSheet);
    expect(
        find.descendant(
            of: sheet, matching: find.byTooltip('Continue Watching options')),
        findsWidgets);
    auth.select(guideUser('another-fictional-account'));
    await t.pumpAndSettle();
    expect(find.descendant(of: sheet, matching: find.text('Return to Home')),
        findsOneWidget);
    expect(
        find.descendant(
            of: sheet, matching: find.byType(HomeContinueWatchingCue)),
        findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
