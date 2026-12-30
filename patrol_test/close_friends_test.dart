import 'package:patrol/patrol.dart';
import '../test/features/close_friends/recommendations_journey.dart';

void main() {
  patrolTest('Request, cancel, accept and remove a Close Friend',
      ($) => closeRequestJourney($.tester));
  patrolTest('Accept a show, decline a film and see the sender on Watchlist',
      ($) => recommendationsJourney($.tester));
}
