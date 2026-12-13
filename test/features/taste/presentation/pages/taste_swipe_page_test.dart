import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../support/taste_swipe_journey.dart';

void main() {
  testWidgets(
      'real swipe page persists gestures and retry, neutral Skip, Undo and exit',
      tasteSwipeJourney);
  testWidgets('swipes retain buttons and saved Undo with Reduce Motion',
      (tester) => tasteSwipeJourney(tester, reduceMotion: true));
  testWidgets(
      'system Back after saved swipes returns to Profile and refreshes after navigation',
      (tester) => tasteSwipeJourney(tester, systemBack: true));
  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(1024, 768)
  ]) {
    testWidgets('swipe flow wraps and scrolls at $size and 2x text',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tasteSwipeJourney(tester, scale: 2, light: true);
    });
  }
}
