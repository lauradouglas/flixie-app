import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/models/season_rating.dart';
import 'package:flixie_app/features/movies/presentation/widgets/season_rating_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/season_ratings_section.dart';
import 'package:flixie_app/features/movies/presentation/widgets/season_ratings_previews.dart';

Widget app(Widget child, {double scale = 1, bool light = false}) => MaterialApp(
    theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
    builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!),
    home: Scaffold(
        body: SingleChildScrollView(
            padding: const EdgeInsets.all(16), child: child)));

void main() {
  testWidgets('selecting seasons and audience updates score and rate target',
      (tester) async {
    SeasonRating? chosen;
    await tester.pumpWidget(app(SeasonRatingsSection(
        data: seasonRatingsPreviewData,
        loading: false,
        failed: false,
        signedIn: true,
        onRetry: () {},
        onRate: (s) => chosen = s)));
    expect(find.text('6.2 / 10'), findsOneWidget);
    await tester.tap(find.widgetWithText(FlixiePill, 'Friends'));
    await tester.pumpAndSettle();
    expect(find.text('6.5 / 10'), findsOneWidget);
    await tester.tap(find.text('S1'));
    await tester.pumpAndSettle();
    expect(find.text('9.0 / 10'), findsOneWidget);
    await tester.ensureVisible(find.text('Edit your season rating'));
    await tester.tap(find.text('Edit your season rating'));
    expect(chosen!.seasonNumber, 1);
    await tester.tap(find.widgetWithText(FlixiePill, 'You'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('S3'));
    await tester.pumpAndSettle();
    expect(find.text('Unrated'), findsOneWidget);
    expect(find.byKey(const ValueKey('season-point-3')), findsNothing);
  });
  testWidgets('future, sparse and guest states retain correct choices',
      (tester) async {
    const data = SeasonRatings(showId: 1, seasons: [
      SeasonRating(
          seasonId: 1,
          seasonNumber: 1,
          name: 'Season 1',
          canRate: true,
          community: SeasonScore(count: 1)),
      SeasonRating(
          seasonId: 2,
          seasonNumber: 2,
          name: 'Season 2',
          canRate: false,
          releaseStatus: 'upcoming'),
    ]);
    await tester.pumpWidget(app(SeasonRatingsSection(
        data: data,
        loading: false,
        failed: false,
        signedIn: false,
        onRetry: () {},
        onRate: (_) {})));
    expect(find.text('1 rating · Needs 3 ratings to show a score'),
        findsOneWidget);
    for (final audience in ['Community', 'Friends', 'You']) {
      expect(find.widgetWithText(FlixiePill, audience), findsNothing);
    }
    await tester.tap(find.text('S2'));
    await tester.pumpAndSettle();
    expect(find.text('This season hasn’t aired yet.'), findsOneWidget);
    expect(find.text('Rate this season'), findsNothing);
  });
  testWidgets('failed save preserves the chosen season score for retry',
      (tester) async {
    var fail = true;
    final writes = <double?>[];
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
            body: SeasonRatingSheet(
                showTitle: 'The Newsroom',
                seasonNumber: 3,
                overallRating: 8,
                onSave: (score) async {
                  writes.add(score);
                  if (fail) throw StateError('offline');
                }))));
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'Save season rating'))
            .onPressed,
        isNull);
    tester.widget<Slider>(find.byType(Slider)).onChanged!(6.5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save season rating'));
    await tester.pumpAndSettle();
    expect(find.text('Your season rating couldn’t be saved. Please try again.'),
        findsOneWidget);
    expect(find.text('6.5 / 10'), findsOneWidget);
    expect(writes, [6.5]);
    fail = false;
    await tester.tap(find.text('Save season rating'));
    await tester.pumpAndSettle();
    expect(writes, [6.5, 6.5]);
  });
  for (final spec in [
    (const Size(320, 760), 1.0),
    (const Size(440, 900), 1.0),
    (const Size(820, 1000), 1.0),
    (const Size(844, 390), 1.0),
    (const Size(320, 760), 2.0),
  ]) {
    testWidgets('curve and rating sheet fit ${spec.$1} at ${spec.$2}x text',
        (tester) async {
      tester.view.physicalSize = spec.$1;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(spec.$2)),
              child: child!),
          home: const SeasonRatingsPreview()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Rate this season'));
      await tester.tap(find.text('Rate this season'));
      await tester.pumpAndSettle();
      expect(find.text('Rate Season 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('long series remain selectable with missing seasons left blank',
      (tester) async {
    final data = SeasonRatings(
        showId: 1,
        seasons: List.generate(
            22,
            (i) => SeasonRating(
                seasonId: i + 1,
                seasonNumber: i + 1,
                name: 'Season ${i + 1}',
                canRate: true,
                community: i == 9
                    ? const SeasonScore()
                    : const SeasonScore(average: 8, count: 3))));
    await tester.pumpWidget(app(SeasonRatingsSection(
        data: data,
        loading: false,
        failed: false,
        signedIn: true,
        onRetry: () {},
        onRate: (_) {})));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('season-point-10')), findsNothing);
    await tester.ensureVisible(find.widgetWithText(FlixiePill, 'S10'));
    await tester.tap(find.widgetWithText(FlixiePill, 'S10'));
    await tester.pumpAndSettle();
    expect(find.text('No ratings yet'), findsOneWidget);
    expect(
        tester.widgetList<Scrollable>(find.byType(Scrollable)).where((s) =>
            s.axisDirection == AxisDirection.left ||
            s.axisDirection == AxisDirection.right),
        isEmpty);
    await tester.ensureVisible(find.widgetWithText(FlixiePill, 'S22'));
    await tester.tap(find.widgetWithText(FlixiePill, 'S22'));
    await tester.pumpAndSettle();
    expect(find.text('Season 22'), findsOneWidget);
  });
}
