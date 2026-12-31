import 'package:patrol/patrol.dart';
import '../test/features/saved_for_us/saved_for_us_journey.dart';

void main() {
  patrolTest('Switch friends and open their completed Watch Plans',
      ($) => switchCollectionsJourney($.tester));
  patrolTest('Accept a shared title and start a Watch Plan with that friend',
      ($) => pairJourney($.tester));
}
