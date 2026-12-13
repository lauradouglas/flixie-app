import 'package:patrol/patrol.dart';
import '../test/support/watchlist_opportunity_journey.dart';

void main() {
  patrolTest(
      'saved-film shortcuts filter new services, cinema and included films',
      ($) async {
    await watchlistOpportunityJourney($.tester);
  });
}
