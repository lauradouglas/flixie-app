import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'season_ratings_saved_score_test.dart' show section, sharpObjects;
import 'season_ratings_widgets_test.dart' show app;

void main() {
  for (final view in [
    ('small-large-text', const Size(320, 568), 2.0, false),
    ('landscape', const Size(844, 390), 1.5, false),
    ('tablet-light', const Size(834, 1194), 1.3, true),
  ]) {
    testWidgets(
        'personal point and pending community score remain reachable: ${view.$1}',
        (t) async {
      t.view.physicalSize = view.$2;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
          app(section(sharpObjects(own: 9)), scale: view.$3, light: view.$4));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('season-point-1')), findsOneWidget);
      await t.ensureVisible(find.widgetWithText(FlixiePill, 'Community'));
      await t.tap(find.widgetWithText(FlixiePill, 'Community'));
      await t.pumpAndSettle();
      expect(find.text('Score pending'), findsOneWidget);
      expect(find.text('Unrated'), findsNothing);
      await t.ensureVisible(find.text('View your ratings'));
      await t.tap(find.text('View your ratings'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('season-point-1')), findsOneWidget);
      await t.ensureVisible(find.text('9.0 / 10'));
      expect(t.takeException(), isNull);
    });
  }
}
