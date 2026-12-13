import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/watchlist_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/movie_detail_screen.dart';
import 'package:flixie_app/features/pick_for_us/pick_for_us_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_discovery_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/find_tonights_film_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/trending_carousel.dart';
import 'package:flixie_app/features/home/presentation/widgets/compact_trending_carousel.dart';
import 'startup_handoff_fixture.dart';

Future<void> runHomeCompositionJourney(WidgetTester t,
    {bool artworkServer = false}) async {
  final f = StartupHandoffFixture()
    ..friendInteractions = [
      {
        'friendId': 'fictional-jo',
        'username': 'Jo',
        'watchlist': true,
        'favorite': false,
        'profileBadges': ['FOUNDER']
      },
      {
        'friendId': 'fictional-robin',
        'username': 'Robin',
        'watchlist': false,
        'favorite': true,
        'profileBadges': ['EARLY_ADOPTER']
      },
      {
        'friendId': 'fictional-alex',
        'username': 'Alex',
        'watchlist': true,
        'favorite': true,
        'profileBadges': ['VERIFIED']
      },
    ];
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
    expect(find.byType(HomeDiscoverySection), findsOneWidget);
    expect(find.byType(HomeJournalShortcuts), findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(HomePickActions),
            matching: find.byIcon(Icons.shuffle)),
        findsWidgets);
    expect(find.byType(TrendingCarousel), findsNothing);
    final compact =
        t.widget<CompactTrendingCarousel>(find.byType(CompactTrendingCarousel));
    expect(compact.movies.take(3).map((m) => m.name),
        ['Alien', 'Past Lives', 'The Grand Budapest Hotel']);
    expect(t.takeException(), isNull, reason: 'Compact Trending must fit Home');
    final friendSummary = find.text('2 on watchlist');
    await t.ensureVisible(friendSummary);
    await t.pump();
    await t.tap(friendSummary);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    final friendsSheet = find.byType(BottomSheet);
    expect(find.descendant(of: friendsSheet, matching: find.text('Jo')),
        findsOneWidget);
    expect(find.descendant(of: friendsSheet, matching: find.text('Robin')),
        findsOneWidget);
    expect(find.descendant(of: friendsSheet, matching: find.text('Alex')),
        findsOneWidget);
    expect(
        find.descendant(of: friendsSheet, matching: find.text('On watchlist')),
        findsNWidgets(2));
    expect(find.descendant(of: friendsSheet, matching: find.text('Favourited')),
        findsNWidgets(2));
    expect(t.takeException(), isNull, reason: 'The friends sheet must fit');
    await t.tap(find.byTooltip('Close friends’ activity'));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(BottomSheet), findsNothing);
    await t
        .ensureVisible(find.byKey(const ValueKey('home-discovery-watchlist')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('home-discovery-watchlist')));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump();
    expect(find.byType(HomeSavedFilmRail), findsOneWidget);
    final discovery = find.byType(HomeDiscoverySection);
    final seeAll =
        find.descendant(of: discovery, matching: find.text('See all'));
    await t.ensureVisible(seeAll);
    await t.pump();
    await t.tap(seeAll);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(WatchlistScreen), findsOneWidget);
    expect(
        t
            .widget<StatefulNavigationShell>(
                find.byType(StatefulNavigationShell))
            .currentIndex,
        2);
    f.router.go('/');
    for (var i = 0; i < 7; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await t
        .ensureVisible(find.byKey(const ValueKey('home-discovery-trending')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('home-discovery-trending')));
    await t.pump();
    await t.ensureVisible(seeAll);
    await t.pump();
    await t.tap(seeAll);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(TrendingCarousel), findsOneWidget);
    // Real film details closes the browsing sheet first, leaving one navigable destination.
    final details = find
        .descendant(
            of: find.byType(TrendingCarousel),
            matching: find.byTooltip('Details'))
        .first;
    await t.ensureVisible(details);
    await t.pump();
    await t.tap(details);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(MovieDetailScreen), findsOneWidget);
    expect(
        t
            .widget<MovieDetailScreen>(find.byType(MovieDetailScreen))
            .movieId
            .toString(),
        '348');
    expect(find.byType(BottomSheet), findsNothing);
    f.router.go('/');
    for (var i = 0; i < 7; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(t.getTopLeft(find.byType(HomePickActions)).dy,
        lessThan(t.getTopLeft(find.byType(HomeDiscoverySection)).dy));
    await t.ensureVisible(find.text('Pick together'));
    await t.tap(find.text('Pick together'));
    for (var i = 0; i < 7; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(
        t.widget<PickForUsScreen>(find.byType(PickForUsScreen)).initialCompany,
        'friend');
    f.router.pop();
    for (var i = 0; i < 7; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.ensureVisible(find.text('Pick for me'));
    await t.pump();
    await t.tap(find.text('Pick for me'));
    for (var i = 0; i < 7; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(PickForUsScreen), findsOneWidget);
    expect(
        t.widget<PickForUsScreen>(find.byType(PickForUsScreen)).initialCompany,
        'solo');
    expect(t.takeException(), isNull);
    expect(f.requests.where((r) => r.method == 'DELETE'), isEmpty);
  } finally {
    await t.pumpWidget(const SizedBox());
    await f.dispose();
    await t.pump();
  }
}
