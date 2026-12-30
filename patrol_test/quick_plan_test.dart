import 'package:patrol/patrol.dart';
import '../test/features/watch_plans/quick_invite_journey.dart';

void main() {
  patrolTest('One film and a friend without a second film picker',
      ($) => quickInviteJourney($.tester));
}
