import '../test/features/close_friends/directory_journey.dart';
import 'package:patrol/patrol.dart';
import '../test/features/close_friends/recommendations_journey.dart';

void main() {
  patrolTest('Invite one friend and then select two others in Friends',
      ($) => directoryJourney($.tester));
  patrolTest(
      'Invite with a recommendation and respond to the two choices separately',
      ($) => combinedInviteJourney($.tester));
  patrolTest('Request, cancel, accept and remove a Close Friend',
      ($) => closeRequestJourney($.tester));
  patrolTest('Accept a show, decline a film and see the sender on Watchlist',
      ($) => recommendationsJourney($.tester));
}
