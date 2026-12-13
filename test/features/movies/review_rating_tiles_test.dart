import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/widgets/review/review_rating_tiles.dart';

void main() {
  testWidgets('ten scores form balanced rows and report the selected value',
      (tester) async {
    int? score;
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
            body: Padding(
                padding: const EdgeInsets.all(24),
                child: ReviewRatingTiles(
                    rating: 7, onSelected: (value) => score = value)))));
    Finder tile(int value) => find.byKey(ValueKey('review-rating-$value'));
    expect(tester.getTopLeft(tile(1)).dy, tester.getTopLeft(tile(5)).dy);
    expect(tester.getTopLeft(tile(6)).dy, tester.getTopLeft(tile(10)).dy);
    expect(tester.getTopLeft(tile(1)).dx, tester.getTopLeft(tile(6)).dx);
    expect(tester.getSize(tile(10)).width, greaterThanOrEqualTo(44));
    expect(tester.getSize(tile(10)).height, greaterThanOrEqualTo(44));
    await tester.tap(tile(9));
    expect(score, 9);
    expect(tester.takeException(), isNull);
  });
}
