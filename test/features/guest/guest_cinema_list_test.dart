import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_cinema_rail.dart';
import 'package:flixie_app/features/guest/presentation/widgets/guest_home_sheets.dart';
import 'package:flixie_app/models/movie_short.dart';

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets('cinema rail scrolls to more releases at scale $scale',
        (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final movies = List.generate(
          4,
          (i) => MovieShort(
              id: i,
              name: 'Cinema film $i',
              overview: 'A real plot preview.',
              releaseDate: '2026-10-16',
              voteAverage: [7.24, null, 0.0, 10.1][i],
              trailer: const Trailer(key: 'fixture')));
      int? opened;
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: Scaffold(
              body: SingleChildScrollView(
                  child: HomeCinemaRail(
                      movies: movies, onDetails: (m) => opened = m.id)))));
      expect(find.byType(PageView), findsNothing);
      expect(find.text('7.2/10'), findsOneWidget);
      expect(find.textContaining('/10'), findsOneWidget);
      await tester.tap(find.text('7.2/10'));
      expect(opened, 0);
      opened = null;
      expect(find.text('Cinema film 3').hitTestable(), findsNothing);
      await tester.tap(find.text('Cinema film 0'));
      expect(opened, 0);
      await tester.drag(find.text('Cinema film 0'), const Offset(-600, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cinema film 3'));
      expect(opened, 3);

      int? saved, played;
      final sheet = showGuestCatalogue(
          tester.element(find.byType(HomeCinemaRail)),
          heading: 'In cinemas',
          showRatings: true,
          movies: movies,
          onDetails: (movie) => opened = movie.id,
          onSave: (movie) => saved = movie.id,
          onTrailer: (movie) => played = movie.id);
      await tester.pumpAndSettle();
      expect(
          find.descendant(
              of: find.byType(BottomSheet), matching: find.text('7.2/10')),
          findsOneWidget);
      await tester.ensureVisible(find.byTooltip('Save Cinema film 0'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Save Cinema film 0'));
      expect(saved, 0);
      await tester.ensureVisible(find.byTooltip('Play Cinema film 0 trailer'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Play Cinema film 0 trailer'));
      await tester.pumpAndSettle();
      await sheet;
      expect(played, 0);
      expect(find.byType(BottomSheet), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
