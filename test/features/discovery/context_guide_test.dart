import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/discovery/presentation/widgets/context_guide.dart';
import '../../support/context_sheet_capture.dart';

void main() {
  setUpAll(loadSheetFonts);
  for (final (guide, size, scale, light) in [
    for (final guide in ContextGuide.values)
      (guide, const Size(390, 844), 1.0, false),
    (ContextGuide.tv, const Size(320, 568), 2.0, false),
    (ContextGuide.lists, const Size(834, 1194), 1.0, true),
    (ContextGuide.ratings, const Size(844, 390), 2.0, false),
  ]) {
    testWidgets(
        '${guide.name} guide expands, dismisses and starts its action at $size ×$scale',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      var starts = 0, links = 0;
      await tester.pumpWidget(RepaintBoundary(
          key: const ValueKey('guide-capture'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
            home: Scaffold(
                appBar: AppBar(
                    title: Text(guide.tooltip.split(' guide').first),
                    actions: [
                  ContextGuideButton(
                      guide: guide,
                      onStart: () => starts++,
                      onOpenWatchlist:
                          guide == ContextGuide.lists ? () => links++ : null),
                ])),
          )));
      final open = find.byTooltip(guide.tooltip);
      final launcher = tester.element(open);
      await tester.runAsync(() async {
        for (final path in [
          'assets/images/why-flixie-alien.jpg',
          'assets/editorial/posters/arrival.jpg',
          'assets/editorial/posters/get-out.jpg',
          'assets/editorial/posters/aftersun.jpg'
        ]) {
          await precacheImage(AssetImage(path), launcher);
        }
      });
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(find.text(guide.title), findsOneWidget);
      await captureSheet(tester, '${guide.name}-${size.width.toInt()}');
      await tester.ensureVisible(find.text(guide.question));
      await tester.tap(find.text(guide.question));
      await tester.pumpAndSettle();
      expect(find.text(guide.answer), findsOneWidget);
      if (guide == ContextGuide.lists) {
        await tester.ensureVisible(find.text('Open Watchlist'));
        await tester.tap(find.text('Open Watchlist'));
      } else {
        await tester.ensureVisible(find.text('Got it'));
        await tester.tap(find.text('Got it'));
      }
      await tester.pumpAndSettle();
      expect(links, guide == ContextGuide.lists ? 1 : 0);
      expect(starts, 0);
      await tester.tap(open);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(guide.action));
      await tester.tap(find.text(guide.action));
      await tester.pumpAndSettle();
      expect(starts, 1);
      expect(find.text(guide.title), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
