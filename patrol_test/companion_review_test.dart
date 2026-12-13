import 'package:shared_preferences/shared_preferences.dart';
import 'package:patrol/patrol.dart';
import 'support/companion_review_journey.dart';

void main() {
  patrolTest('companion watch, rating, rejected review retry, recap and edit',
      ($) async {
    // Patrol is a test target outside the analyzer’s conventional test/ path.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      'app_review.last_prompt.store-viewer':
          DateTime.now().millisecondsSinceEpoch
    });
    await companionReviewJourney($.tester,
        rejectFirstReview: true,
        enterText: (finder, value) => $(finder).enterText(value));
  }, tags: ['companion-review']);
}
