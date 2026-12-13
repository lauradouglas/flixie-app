import 'package:patrol/patrol.dart';
import '../test/support/season_ratings_journey.dart';

void main() {
  patrolTest(
      'Season curve saves, retries and removes without changing show rating or viewing progress',
      ($) async {
    await seasonRatingsJourney($.tester);
  });
}
