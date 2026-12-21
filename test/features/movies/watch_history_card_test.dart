import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_history_card.dart';

Future<void> pumpHistoryRow(
  WidgetTester tester,
  WatchHistoryCard card, {
  Size size = const Size(390, 844),
  double textScale = 1,
  bool light = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(MaterialApp(
    theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
    home: MediaQuery(
      data:
          MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
      child: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: card,
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('row opens the film; repeat count opens only its watch history',
      (tester) async {
    var opened = 0;
    var compared = 0;
    await pumpHistoryRow(
      tester,
      WatchHistoryCard(
        compact: true,
        title: 'Alien',
        formattedDate: '18 Dec 2026',
        rating: 9,
        watchCount: 2,
        onTap: () => opened++,
        onCompare: () => compared++,
      ),
    );

    expect(find.text('18 Dec 2026'), findsOneWidget);
    expect(find.text('9.0/10'), findsOneWidget);
    expect(find.text('View watch history'), findsNothing);
    expect(
      tester.getCenter(find.text('9.0/10')).dy,
      closeTo(tester.getCenter(find.text('2 watches')).dy, 1),
    );
    final poster = find.byType(AspectRatio);
    final posterSize = tester.getSize(poster);
    expect(posterSize.width / posterSize.height, closeTo(2 / 3, 0.001));
    await tester.tap(poster);
    await tester.pumpAndSettle();
    expect(opened, 1);

    await tester.tap(find.text('2 watches'));
    await tester.pumpAndSettle();
    expect(compared, 1);
    expect(opened, 1);
    expect(tester.getSize(find.byType(TextButton)).height,
        greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'single watches keep comparison, logging, editing and review actions',
      (tester) async {
    final actions = <String>[];
    await pumpHistoryRow(
      tester,
      WatchHistoryCard(
        compact: true,
        title: 'Arrival',
        formattedDate: '12 Dec 2026',
        watchCount: 1,
        reviewed: true,
        onTap: () => actions.add('open'),
        onCompare: () => actions.add('compare'),
        onLogAgain: () => actions.add('log'),
        onEditEntry: () => actions.add('edit'),
        onWriteReview: () => actions.add('review'),
      ),
    );

    expect(find.text('1 watch'), findsNothing);
    expect(find.text('Reviewed'), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);
    final menu = find.byTooltip('Actions for Arrival');
    expect(tester.getSize(menu).shortestSide, greaterThanOrEqualTo(48));
    for (final (label, outcome) in [
      ('Then & now', 'compare'),
      ('Log another watch', 'log'),
      ('Edit latest entry', 'edit'),
      ('Write a review', 'review'),
    ]) {
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(actions.last, outcome);
    }
    expect(actions, ['compare', 'log', 'edit', 'review']);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'missing film data stays explicit without inventing a date or score',
      (tester) async {
    await pumpHistoryRow(
      tester,
      WatchHistoryCard(
        compact: true,
        title: 'Memento',
        formattedDate: '',
        onTap: () {},
      ),
    );
    expect(find.text('Date unsure'), findsOneWidget);
    expect(find.text('No rating'), findsOneWidget);
    expect(find.text('0.0/10'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'shows retain collection-date wording and their detail menu action',
      (tester) async {
    var opened = 0;
    await pumpHistoryRow(
      tester,
      WatchHistoryCard(
        compact: true,
        title: 'Alien: Earth',
        dateLabel: 'Added to watched',
        formattedDate: '12 Dec 2026',
        onTap: () => opened++,
      ),
    );
    expect(find.text('Added to watched 12 Dec 2026'), findsOneWidget);
    await tester.tap(find.byTooltip('Actions for Alien: Earth'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View show details'));
    await tester.pumpAndSettle();
    expect(opened, 1);
    expect(tester.takeException(), isNull);
  });

  for (final (size, scale, light) in [
    (const Size(320, 568), 1.0, false),
    (const Size(320, 568), 2.0, true),
    (const Size(430, 932), 1.0, true),
    (const Size(844, 390), 2.0, false),
    (const Size(1024, 768), 2.0, true),
  ]) {
    testWidgets('long compact rows and watch actions reflow at $size / $scale',
        (tester) async {
      var compared = false;
      const title = 'Spider-Man: Across the Spider-Verse';
      await pumpHistoryRow(
        tester,
        WatchHistoryCard(
          compact: true,
          title: title,
          formattedDate: '18 December 2026',
          rating: 10,
          watchCount: 12,
          reviewed: true,
          onTap: () {},
          onCompare: () => compared = true,
        ),
        size: size,
        textScale: scale,
        light: light,
      );

      expect(tester.widget<Text>(find.text(title)).maxLines, isNull);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('12 watches'));
      await tester.tap(find.text('12 watches'));
      await tester.pumpAndSettle();
      expect(compared, isTrue);
      expect(find.text('Reviewed'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
