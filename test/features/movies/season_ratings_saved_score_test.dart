import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/movies/models/season_rating.dart';
import 'package:flixie_app/features/movies/presentation/widgets/season_ratings_section.dart';
import 'season_ratings_widgets_test.dart' show app;

SeasonRatings sharpObjects({double? own}) =>
    SeasonRatings(showId: 70453, seasons: [
      SeasonRating(
          seasonId: 85497,
          seasonNumber: 1,
          name: 'Season 1',
          canRate: true,
          community: const SeasonScore(count: 1),
          userRating: own),
    ]);

Widget section(SeasonRatings data) => SeasonRatingsSection(
    data: data,
    loading: false,
    failed: false,
    signedIn: true,
    onRetry: () {},
    onRate: (_) {});

void main() {
  testWidgets(
      'a saved personal score is selected and plotted before community has three ratings',
      (t) async {
    await t.pumpWidget(app(section(sharpObjects(own: 9))));
    expect(
        t.widget<FlixiePill>(find.widgetWithText(FlixiePill, 'You')).selected,
        isTrue);
    expect(find.text('9.0 / 10'), findsOneWidget);
    expect(find.byKey(const ValueKey('season-point-1')), findsOneWidget);
    await t.tap(find.widgetWithText(FlixiePill, 'Community'));
    await t.pumpAndSettle();
    expect(find.text('Unrated'), findsNothing);
    expect(find.text('Score pending'), findsOneWidget);
    expect(find.text('1 rating · Needs 3 ratings to show a score'),
        findsOneWidget);
    expect(find.text('No community scores to show yet.'), findsOneWidget);
    expect(find.text('9.0 / 10'), findsOneWidget);
    await t.ensureVisible(find.text('View your ratings'));
    await t.tap(find.text('View your ratings'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('season-point-1')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'publishing a new season rating switches the selected community view to the saved point',
      (t) async {
    await t.pumpWidget(app(section(sharpObjects())));
    expect(
        t
            .widget<FlixiePill>(find.widgetWithText(FlixiePill, 'Community'))
            .selected,
        isTrue);
    await t.pumpWidget(app(section(sharpObjects(own: 9))));
    await t.pumpAndSettle();
    expect(
        t.widget<FlixiePill>(find.widgetWithText(FlixiePill, 'You')).selected,
        isTrue);
    expect(find.byKey(const ValueKey('season-point-1')), findsOneWidget);
    expect(find.text('9.0 / 10'), findsOneWidget);
    await t.tap(find.widgetWithText(FlixiePill, 'Community'));
    await t.pumpWidget(app(section(sharpObjects(own: 9))));
    await t.pumpAndSettle();
    expect(
        t
            .widget<FlixiePill>(find.widgetWithText(FlixiePill, 'Community'))
            .selected,
        isTrue,
        reason:
            'An unchanged background read preserves an explicit audience choice.');
  });
}
