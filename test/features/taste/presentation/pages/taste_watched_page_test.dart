import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../support/taste_watched_journey.dart';

void main() {
  testWidgets(
      'watched action can cancel, save without rating, rate and retry safely',
      tasteWatchedJourney);
  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(1024, 768)
  ]) {
    testWidgets('watch logging wraps and scrolls at $size with 2x text',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tasteWatchedJourney(tester, scale: 2, light: true);
    });
  }
}
