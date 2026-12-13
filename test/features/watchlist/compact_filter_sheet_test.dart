import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/watchlist/models/watchlist_filters.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/filter_sheet.dart';
import '../../support/context_sheet_capture.dart';

void main() {
  setUpAll(loadSheetFonts);
  for (final (size, scale) in [
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 2.0),
    (const Size(844, 390), 2.0),
    (const Size(834, 1194), 1.0)
  ]) {
    testWidgets('draft count, search, apply and cancel at $size ×$scale',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final applied = WatchlistFilters();
      await tester.pumpWidget(RepaintBoundary(
          key: const ValueKey('guide-capture'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.darkTheme,
            home: Scaffold(
                appBar: AppBar(title: const Text('Watchlist')),
                body: Builder(
                    builder: (context) => TextButton(
                        onPressed: () async {
                          final result =
                              await showModalBottomSheet<WatchlistFilters>(
                            context: context,
                            useSafeArea: true,
                            useRootNavigator: true,
                            isScrollControlled: true,
                            showDragHandle: true,
                            backgroundColor: context.colors.surface,
                            constraints: BoxConstraints(
                                maxWidth: 560, maxHeight: size.height * .92),
                            builder: (_) => WatchlistFilterSheet(
                              initial: applied,
                              genres: const [
                                'Drama',
                                'Horror',
                                'Science Fiction',
                                'Thriller'
                              ],
                              years: const [2022, 1979],
                              countMatches: (draft) => [
                                ('Drama', 88),
                                ('Science Fiction', 117),
                                ('Horror', 135),
                              ]
                                  .where((title) =>
                                      (draft.genre == null ||
                                          title.$1 == draft.genre) &&
                                      (draft.maxRuntime == null ||
                                          title.$2 <= draft.maxRuntime!))
                                  .length,
                            ),
                          );
                          if (result != null) {
                            applied.applySortAndFilter(result);
                          }
                        },
                        child: const Text('Open filters')))),
          )));
      Future<void> tap(String label) async {
        final target = find.text(label).last;
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap('Open filters');
      expect(find.text('Show 3 titles'), findsOneWidget);
      await tap('Up to 2 hours');
      expect(find.text('Show 2 titles'), findsOneWidget);
      await tap('Sci-fi');
      expect(find.text('Show 1 title'), findsOneWidget);
      expect(applied.maxRuntime, isNull);
      await captureSheet(tester, 'filters-${size.width.toInt()}');
      await tap('All genres');
      await tester.enterText(find.byType(TextField), 'hor');
      await tester.pumpAndSettle();
      await tap('Horror');
      await tap('Show 0 titles');
      expect(applied.genre, 'Horror');
      expect(applied.maxRuntime, 120);
      await tap('Open filters');
      await tap('Reset');
      expect(find.text('Show 3 titles'), findsOneWidget);
      await tester.ensureVisible(find.byTooltip('Cancel filters'));
      await tester.tap(find.byTooltip('Cancel filters'));
      await tester.pumpAndSettle();
      expect(applied.genre, 'Horror');
      await tap('Open filters');
      await tap('More times');
      await tap('Up to 2h 30m');
      await tap('Recently added');
      await tap('Shortest first');
      await tap('Any year');
      await tap('1979');
      final rating = find.widgetWithText(TextButton, 'Any');
      await tester.ensureVisible(rating);
      await tester.tap(rating);
      await tester.pumpAndSettle();
      await tap('7 or higher');
      await tap('Show 1 title');
      expect(
          (applied.sort, applied.maxRuntime, applied.year, applied.minRating),
          ('runtimeAsc', 150, 1979, 7.0));
      expect(tester.takeException(), isNull);
    });
  }
}
