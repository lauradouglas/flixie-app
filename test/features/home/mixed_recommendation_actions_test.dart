import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_spotlight_carousel.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:flixie_app/features/movies/presentation/pages/show_detail_screen.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_log_sheet.dart';
import 'support/startup_handoff_fixture.dart';

void main() {
  testWidgets(
      'mixed Home opens, saves, hides and restores the show independently of a matching film ID',
      (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final f = StartupHandoffFixture()
      ..personalisedPicks = true
      ..allowShowSaves = true
      ..hasWatchSoon = false
      ..showDetails = {'id': 348, 'name': 'Attack on Titan'}
      ..recommendationPicks = [
        {'id': 348, 'name': 'Alien', 'mediaType': 'movie'},
        {
          'id': 348,
          'name': 'Attack on Titan',
          'mediaType': 'show',
          'sourceTypes': ['taste_profile']
        },
        {'id': 666277, 'name': 'Past Lives', 'mediaType': 'movie'}
      ];
    await f.install();
    try {
      await t.pumpWidget(Provider<MovieService>(
          create: (_) => MovieService(), child: f.app()));
      f.resolveSession();
      f.releaseLibrary();
      f.releaseTrending();
      f.releasePlans();
      for (var i = 0; i < 25; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      final tab = find.byKey(const ValueKey('home-discovery-forYou'));
      await t.ensureVisible(tab);
      await t.tap(tab);
      await t.pumpAndSettle();
      final second = find.bySemanticsLabel('Show Attack on Titan, 2 of 3');
      await reveal(t, second);
      await t.tap(second);
      await t.pumpAndSettle();
      final episodes = find.text('Attack on Titan');
      await reveal(t, episodes);
      await t.tap(episodes);
      await t.pumpAndSettle();
      final details = t.widget<ShowDetailScreen>(find.byType(ShowDetailScreen));
      expect(details.showId, '348');
      expect(details.source, DetailSource.justForYou);
      expect(find.byType(RewatchLogSheet), findsNothing);
      f.router.pop();
      await t.pumpAndSettle();
      final save = find.byKey(const ValueKey('home-pick-save--348'));
      await reveal(t, save);
      await t.tap(save);
      await t.pumpAndSettle();
      expect(
          f.requests.any((r) =>
              r.method == 'POST' && r.url.path.endsWith('/show/watchlist/348')),
          isTrue);
      expect(f.auth.dbUser!.showWatchlist!.any((row) => row['showId'] == 348),
          isTrue);
      expect(f.auth.dbUser!.isMovieInWatchlist(348), isTrue);
      final options = find.byKey(const ValueKey('home-pick-options--348'));
      await reveal(t, options);
      await t.tap(options);
      await t.pumpAndSettle();
      final hide = find.text('Not interested');
      await t.ensureVisible(hide);
      await t.tap(hide);
      await t.pumpAndSettle();
      expect(f.hiddenShowRecommendations, {348});
      expect(f.hiddenRecommendations, isEmpty);
      List<int> keys() => t
          .widget<HomeSpotlightCarousel>(find.byType(HomeSpotlightCarousel))
          .movies
          .map((m) => m.homeKey)
          .toList();
      expect(keys(), contains(348));
      expect(keys(), isNot(contains(-348)));
      await t.tap(find.text('Undo'));
      await t.pumpAndSettle();
      expect(f.hiddenShowRecommendations, isEmpty);
      expect(keys(), containsAll([348, -348]));
      expect(
          f.requests
              .where((r) => r.method != 'GET')
              .any((r) => r.url.path.contains('/movies/348/not-interested')),
          isFalse);
      expect(t.takeException(), isNull);
    } finally {
      await t.pumpWidget(const SizedBox());
      await f.dispose();
      await t.pump();
    }
  });
}

Future<void> reveal(WidgetTester t, Finder finder) async {
  final element = t.element(finder);
  final scroll = Scrollable.of(element, axis: Axis.vertical).position;
  final height = MediaQuery.sizeOf(element).height;
  scroll.jumpTo((scroll.pixels + t.getCenter(finder).dy - height / 2)
      .clamp(scroll.minScrollExtent, scroll.maxScrollExtent));
  await t.pumpAndSettle();
}
