import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_spotlight_carousel.dart';

void main() {
  const movies = [
    MovieShort(
        id: 348,
        name: 'Alien',
        poster: '/alien.jpg',
        releaseDate: '1979-05-25',
        overview: 'A crew encounters an alien aboard their ship.',
        voteAverage: 8.2,
        trailer: Trailer(key: 'fictional-trailer')),
    MovieShort(
        id: 1,
        mediaType: 'SHOW',
        poster: '/show.jpg',
        name: 'The Odyssey and a very long title that must stay readable'),
  ];
  for (final (size, scale) in [
    (const Size(320, 568), 2.0),
    (const Size(430, 900), 1.0),
    (const Size(844, 390), 2.0),
    (const Size(1024, 768), 2.0),
  ]) {
    testWidgets('complete guest artwork and actions fit $size at $scale',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final details = <MovieShort>[];
      final saves = <int>[], offers = <int>[];
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scale)),
        child: SingleChildScrollView(
            child: HomeSpotlightCarousel(
                movies: movies,
                onDetails: details.add,
                onSave: (m) => saves.add(m.id),
                onWatch: (m) => offers.add(m.id))),
      ))));
      expect(find.text(movies.first.overview!), findsOneWidget);
      expect(find.text('1979  ·  Film'), findsOneWidget);
      final pager = tester.widget<PageView>(find.byType(PageView)).controller!;
      Future<void> reveal(Finder finder, int page) async {
        await tester.ensureVisible(finder);
        pager.jumpToPage(page);
        await tester.pump();
      }

      await reveal(find.text(movies.first.name), 0);
      await tester.tap(find.text(movies.first.name));
      expect(details.map((m) => m.id), [348]);
      expect(details.single.overview, movies.first.overview);
      await reveal(find.text('Where to watch'), 0);
      await tester.tap(find.text('Where to watch'));
      expect(offers, [348]);
      await reveal(find.text('Watchlist').first, 0);
      await tester.tap(find.text('Watchlist').first);
      expect(saves, [348]);
      await tester.dragFrom(
          tester.getCenter(find.text('Watchlist').first) - const Offset(80, 0),
          Offset(-size.width * .85, 0));
      // The page snap finishes independently of animated poster placeholders.
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();
      // The next poster and actions are a single swipe away.
      expect(pager.page, greaterThan(.5));
      await reveal(find.text(movies.last.name), 1);
      await tester.tap(find.text(movies.last.name));
      expect(details.map((m) => m.id), [348, 1]);
      expect(find.text(movies[1].name), findsOneWidget);
      expect(find.text('TV show'), findsOneWidget);
      for (final image in tester
          .widgetList<CachedNetworkImage>(find.byType(CachedNetworkImage))) {
        if (image.color != null) continue; // Decorative blurred background.
        expect(image.fit, BoxFit.contain,
            reason:
                'the entire source image must remain visible without changing its ratio');
      }
      expect(find.text('Favourite'), findsNothing);
      expect(find.text('Plan'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
