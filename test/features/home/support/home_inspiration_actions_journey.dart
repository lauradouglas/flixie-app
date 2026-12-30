import 'package:flixie_app/features/home/presentation/widgets/home_discovery_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_log_sheet.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_spotlight_carousel.dart';
import 'startup_handoff_fixture.dart';

/// Real Home options/composer and feedback endpoints, confined to fictional I/O.
Future<void> runHomeInspirationActionsJourney(WidgetTester t,
    {bool artworkServer = false}) async {
  final f = StartupHandoffFixture()..personalisedPicks = true;
  await f.install(artworkServer: artworkServer);
  try {
    await t.pumpWidget(
        Provider<MovieService>(create: (_) => MovieService(), child: f.app()));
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
    await t.pump();
    expect(
        t
            .widget<HomeSpotlightCarousel>(find.byType(HomeSpotlightCarousel))
            .movies
            .first
            .id,
        348);
    expect(find.text('Saved'), findsOneWidget);
    final seeAll = find.descendant(
        of: find.byType(HomeDiscoverySection), matching: find.text('See all'));
    await t.ensureVisible(seeAll);
    await t.tap(seeAll);
    await t.pumpAndSettle();
    for (final label in [
      'Tune your picks',
      'Flixie Picks',
      'Curated lists & challenges'
    ]) {
      expect(
          find.descendant(
              of: find.byType(BottomSheet), matching: find.text(label)),
          findsOneWidget);
    }
    Navigator.of(t.element(find.byType(BottomSheet))).pop();
    await t.pumpAndSettle();

    final options = find.byKey(const ValueKey('home-pick-options-348'));
    await _revealAction(t, options);
    await t.tap(options);
    await t.pumpAndSettle();
    final seen = find.text('Already seen');
    await t.tap(seen);
    await t.pumpAndSettle();
    expect(find.byType(RewatchLogSheet), findsOneWidget);
    f.router.pop();
    await t.pumpAndSettle();
    await _revealAction(t, options);
    await t.tap(options);
    await t.pumpAndSettle();
    final hide = find.text('Not interested');
    await t.ensureVisible(hide);
    await t.tap(hide);
    await t.pumpAndSettle();
    expect(f.hiddenRecommendations, {348});
    expect(
        t
            .widget<HomeSpotlightCarousel>(find.byType(HomeSpotlightCarousel))
            .movies
            .map((m) => m.id),
        isNot(contains(348)));
    await t.tap(find.text('Undo'));
    await t.pumpAndSettle();
    expect(f.hiddenRecommendations, isEmpty);
    expect(
        t
            .widget<HomeSpotlightCarousel>(find.byType(HomeSpotlightCarousel))
            .movies
            .first
            .id,
        348);
    expect(t.takeException(), isNull);
  } finally {
    await t.pumpWidget(const SizedBox());
    await f.dispose();
    await t.pump();
  }
}

Future<void> _revealAction(WidgetTester t, Finder action) async {
  // Keep the chosen horizontal page while revealing its action in Home.
  final element = t.element(action);
  final position = Scrollable.of(element, axis: Axis.vertical).position;
  final screen = MediaQuery.sizeOf(element);
  position.jumpTo((position.pixels + t.getCenter(action).dy - screen.height / 2)
      .clamp(position.minScrollExtent, position.maxScrollExtent));
  await t.pumpAndSettle();
}
