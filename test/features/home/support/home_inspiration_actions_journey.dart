import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_log_sheet.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_for_you_carousel.dart';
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
            .widget<HomeForYouCarousel>(find.byType(HomeForYouCarousel))
            .movies
            .first
            .id,
        348);
    expect(find.text('In your watchlist'), findsOneWidget);
    final seen = find.byKey(const ValueKey('home-pick-seen-348'));
    await _revealAction(t, seen);
    await t.tap(seen);
    await t.pumpAndSettle();
    expect(find.byType(RewatchLogSheet), findsOneWidget);
    f.router.pop();
    await t.pumpAndSettle();
    final hide = find.byKey(const ValueKey('home-pick-hide-348'));
    await _revealAction(t, hide);
    await t.tap(hide);
    await t.pumpAndSettle();
    expect(f.hiddenRecommendations, {348});
    expect(
        t
            .widget<HomeForYouCarousel>(find.byType(HomeForYouCarousel))
            .movies
            .map((m) => m.id),
        isNot(contains(348)));
    await t.tap(find.text('Undo'));
    await t.pumpAndSettle();
    expect(f.hiddenRecommendations, isEmpty);
    expect(
        t
            .widget<HomeForYouCarousel>(find.byType(HomeForYouCarousel))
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
