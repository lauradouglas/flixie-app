import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../../patrol_test/support/companion_review_journey.dart';

void main() {
  for (final failure in [false, true]) {
    testWidgets(
        'log companion, rate, post${failure ? ' with retry' : ''}, recap and edit one linked review',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({
        'app_review.last_prompt.store-viewer':
            DateTime.now().millisecondsSinceEpoch
      });
      await companionReviewJourney(tester, rejectFirstReview: failure);
    });
  }
}
