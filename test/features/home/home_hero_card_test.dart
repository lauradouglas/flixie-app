import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_hero_card.dart';
import 'package:flixie_app/models/movie_short.dart';

void main() {
  for (final raw in [
    '2026-10-07',
    'Wed Oct 07 2026',
    'Wednesday, Oct 7 2026'
  ]) {
    testWidgets('release date omits the weekday for $raw', (t) async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: HomeHeroCard(
                      movie:
                          MovieShort(id: 348, name: 'Alien', releaseDate: raw),
                      posterHeight: 200,
                      inWatchlist: false,
                      isUpdating: false,
                      interactions: const [],
                      friendActivityLoading: false,
                      friendActivityFailed: false,
                      contentSized: true,
                      onOpen: () {},
                      onDetails: () {},
                      onWatchlist: () {},
                      onTrailer: () {},
                      onFriendsRetry: () {})))));
      expect(find.text('7 Oct 2026'), findsOneWidget);
      expect(
          find.textContaining(RegExp(r'\b(?:Wed|Wednesday)\b')), findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  for (final size in [
    const Size(320, 800),
    const Size(390, 850),
    const Size(1024, 800),
    const Size(844, 390)
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('hero actions remain usable at $size and text scale $scale',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var saved = false, opened = false;
        await tester.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: Scaffold(
              body: SingleChildScrollView(
                  child: SizedBox(
            width: size.width * .84,
            height: 280 + 220 * scale,
            child: HomeHeroCard(
                movie:
                    const MovieShort(id: 13, name: 'Alien', voteAverage: 8.5),
                posterHeight: 280,
                inWatchlist: false,
                isUpdating: false,
                interactions: const [],
                friendActivityLoading: false,
                friendActivityFailed: false,
                onOpen: () => opened = true,
                onDetails: () {},
                onWatchlist: () => saved = true,
                onTrailer: () {},
                onFriendsRetry: () {}),
          ))),
        ));
        expect(find.text('Film'), findsNothing);
        final bookmark = find.byIcon(Icons.bookmark_outline_rounded);
        expect(tester.getTopLeft(bookmark).dy,
            tester.getTopLeft(find.text('Alien')).dy);
        expect(tester.getTopRight(bookmark).dx,
            greaterThan(tester.getTopRight(find.text('Alien')).dx));
        await tester.ensureVisible(find.byTooltip('Watchlist'));
        await tester.tap(find.byTooltip('Watchlist'));
        expect(saved, true);
        await tester.ensureVisible(find.text('Alien'));
        await tester.tap(find.text('Alien'));
        expect(opened, true);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
