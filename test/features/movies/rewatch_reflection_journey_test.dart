import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../patrol_test/support/companion_review_journey.dart';

void main() {
  testWidgets(
      'complete rewatch keeps companion, cinema and diary note, saves reflection separately and reopens history',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({
      'app_review.last_prompt.store-viewer':
          DateTime.now().millisecondsSinceEpoch
    });
    await rewatchReflectionJourney(tester);
  });
}
