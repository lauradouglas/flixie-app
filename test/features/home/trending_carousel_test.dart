import 'package:flixie_app/features/home/presentation/widgets/home_hero_card.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/features/home/presentation/models/home_section.dart';
import 'package:flixie_app/models/friend_media_interaction.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/home/presentation/widgets/trending_carousel.dart';
import 'package:flixie_app/models/movie_short.dart';

void main() {
  for (final width in [320.0, 1024.0]) {
    testWidgets('trending stops at twelve browsable titles at width $width',
        (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final movies = List.generate(24,
          (index) => MovieShort(id: index + 1, name: 'Trending ${index + 1}'));
      MovieShort? opened;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: TrendingCarousel(
        movies: movies,
        onDetails: (movie) => opened = movie,
        onSave: (_) {},
        onTrailer: (_) {},
      )))));
      await tester.pumpAndSettle();
      if (width < 560) {
        final pages = tester.widget<PageView>(find.byType(PageView));
        expect(pages.childrenDelegate.estimatedChildCount, 12);
        pages.controller!.jumpToPage(11);
        await tester.pumpAndSettle();
        expect(find.text('Trending 12'), findsOneWidget);
        await tester.tap(find.byTooltip('Details').last);
        expect(opened?.id, 12);
      } else {
        final list = tester.widget<ListView>(find.byType(ListView));
        expect(list.childrenDelegate.estimatedChildCount, 23);
        final poster = find.byKey(const ValueKey('trending-poster-12'));
        await tester.scrollUntilVisible(poster, 600,
            scrollable: find.descendant(
                of: find.byType(ListView), matching: find.byType(Scrollable)));
        await tester
            .tap(find.descendant(of: poster, matching: find.byType(InkWell)));
        await tester.pumpAndSettle();
        await tester
            .ensureVisible(find.widgetWithText(TextButton, 'Trending 12'));
        await tester.tap(find.widgetWithText(TextButton, 'Trending 12'));
        expect(opened?.id, 12);
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [
    const Size(390, 900),
    const Size(820, 1180),
    const Size(844, 390)
  ]) {
    testWidgets('Trending hides the synopsis and still opens details at $size',
        (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      var opened = 0;
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: TrendingCarousel(movies: const [
        MovieShort(
            id: 348,
            name: 'Alien',
            overview: 'A crew answers a mysterious signal in deep space.')
      ], onDetails: (_) => opened++, onSave: (_) {}, onTrailer: (_) {})))));
      await t.pumpAndSettle();
      expect(find.text('A crew answers a mysterious signal in deep space.'),
          findsNothing);
      await t.ensureVisible(find.text('Alien').first);
      await t.tap(find.text('Alien').first);
      expect(opened, 1);
      expect(t.takeException(), isNull);
    });
  }

  for (final size in [
    const Size(390, 900),
    const Size(820, 1180),
    const Size(844, 390)
  ]) {
    testWidgets('cinema reuse keeps its description at $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: TrendingCarousel(
                      showDescription: true,
                      movies: const [
                        MovieShort(
                            id: 348,
                            name: 'Alien',
                            overview: 'A cinema description stays available.')
                      ],
                      onDetails: (_) {},
                      onSave: (_) {},
                      onTrailer: (_) {})))));
      await t.pumpAndSettle();
      expect(
          find.text('A cinema description stays available.'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets(
        'carousel fits tallest card and keeps height after swipe at scale $scale',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
            body: SingleChildScrollView(
                child: TrendingCarousel(
          movies: const [
            MovieShort(id: 348, name: 'Alien'),
            MovieShort(
                id: 2,
                name: 'The Odyssey and a very long fictional subtitle',
                overview:
                    'A journey across the seas with a synopsis long enough to fill all three lines on a small phone.',
                releaseDate: '2026-10-09'),
          ],
          onDetails: (_) {},
          onSave: (_) {},
          onTrailer: (_) {},
        ))),
      ));
      final measured = tester
          .widgetList<HomeHeroCard>(
              find.byType(HomeHeroCard, skipOffstage: false))
          .where((card) => find.byWidget(card).evaluate().isEmpty)
          .toList();
      expect(measured.length, 2);
      final heights = measured
          .map((card) =>
              tester.getSize(find.byWidget(card, skipOffstage: false)).height)
          .toList();
      expect(heights[1], greaterThan(heights[0]));
      final tallest = heights.reduce((a, b) => a > b ? a : b);
      expect(
          tester.getSize(find.byType(PageView)).height, closeTo(tallest, .01));
      await tester.drag(find.byType(PageView), const Offset(-280, 0));
      await tester.pumpAndSettle();
      expect(
          tester.getSize(find.byType(PageView)).height, closeTo(tallest, .01));
      expect(find.text('The Odyssey and a very long fictional subtitle'),
          findsOneWidget);
      final synopsis = find.text(
          'A journey across the seas with a synopsis long enough to fill all three lines on a small phone.');
      expect(synopsis, findsNothing);
      final detailsTop = tester
          .getTopLeft(find
              .ancestor(
                  of: find.byTooltip('Details').last,
                  matching: find.byType(Wrap))
              .first)
          .dy;
      final titleRow = find
          .ancestor(
              of: find.text('The Odyssey and a very long fictional subtitle'),
              matching: find.byType(Row))
          .first;
      expect(detailsTop - tester.getBottomLeft(titleRow).dy, closeTo(8, .01));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('phone media pill sits in content below the poster',
      (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: TrendingCarousel(movies: const [
      MovieShort(id: 1399, name: 'Game of Thrones', mediaType: 'SHOW')
    ], onDetails: (_) {}, onSave: (_) {}, onTrailer: (_) {})))));
    await tester.pump();
    final top = tester.getTopLeft(find.byType(HomeHeroCard)).dy;
    expect(tester.getTopLeft(find.text('TV show')).dy,
        greaterThanOrEqualTo(top + 280));
    expect(tester.getTopLeft(find.text('Game of Thrones')).dy,
        greaterThan(tester.getBottomLeft(find.text('TV show')).dy));
    expect(tester.takeException(), isNull);
  });

  for (final width in [390.0, 1024.0]) {
    testWidgets(
        'signed-in show trending friend row loads and updates at width $width',
        (t) async {
      await t.binding.setSurfaceSize(Size(width, 1000));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final activity =
          HomeSection<List<FriendMediaInteraction>>(const [], loading: true);
      addTearDown(activity.dispose);
      final pages = <int>[];
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: TrendingCarousel(
        movies: const [
          MovieShort(id: 348, name: 'Game of Thrones', mediaType: 'SHOW')
        ],
        friendActivity: (_) => activity,
        onPageChanged: pages.add,
        onDetails: (_) {},
        onSave: (_) {},
        onTrailer: (_) {},
      )))));
      await t.pump();
      expect(pages, contains(0));
      activity.update(data: const [
        FriendMediaInteraction(
            userId: 'fictional',
            username: 'Robin',
            onWatchlist: true,
            favourited: true,
            profileBadges: ['fixture-border'])
      ], loading: false);
      await t.pump();
      final avatars =
          t.widgetList<ProfileAvatarView>(find.byType(ProfileAvatarView));
      expect(avatars, isNotEmpty);
      expect(avatars.every((a) => a.profileBadges.contains('fixture-border')),
          isTrue);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('guest trending keeps friend activity hidden', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: TrendingCarousel(
                    movies: const [MovieShort(id: 348, name: 'Alien')],
                    onDetails: (_) {},
                    onSave: (_) {},
                    onTrailer: (_) {})))));
    expect(find.text('No friends have saved or favourited this yet'),
        findsNothing);
  });

  testWidgets(
      'signed-in bookmark shows saved state and blocks repeated pending writes',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var saves = 0;
    Widget build(Set<int> pending) => MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: TrendingCarousel(
                    movies: const [MovieShort(id: 348, name: 'Alien')],
                    savedIds: const {348},
                    pendingIds: pending,
                    onSave: (_) => saves++,
                    onDetails: (_) {},
                    onTrailer: (_) {}))));
    await tester.pumpWidget(build({}));
    expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);
    await tester.tap(find.byTooltip('Remove from watchlist'));
    expect(saves, 1);
    await tester.pumpWidget(build({348}));
    final button = tester.widget<IconButton>(find.descendant(
        of: find.byTooltip('Remove from watchlist'),
        matching: find.byType(IconButton)));
    expect(button.onPressed, isNull);
    expect(tester.takeException(), isNull);
  });
}
