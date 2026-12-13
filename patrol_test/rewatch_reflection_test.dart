import 'package:patrol/patrol.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/companion_review_journey.dart';

void main() {
  patrolTest(
      'rewatch reflection preserves full watch details and earlier history',
      ($) async {
    // Test target lives outside test/.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      'app_review.last_prompt.store-viewer':
          DateTime.now().millisecondsSinceEpoch
    });
    await rewatchReflectionJourney($.tester,
        enterText: (finder, value) => $(finder).enterText(value));
  }, tags: ['rewatch-reflection']);
}
