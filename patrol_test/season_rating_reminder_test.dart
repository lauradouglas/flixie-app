import 'package:patrol/patrol.dart';
import '../test/support/season_rating_reminder_journey.dart';

void main() {
  patrolTest(
      'Completed season Home invitation rates, retries and remembers Not now',
      ($) async => seasonRatingReminderJourney($.tester));
}
