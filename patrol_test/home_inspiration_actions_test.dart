import 'package:patrol/patrol.dart';
import '../test/features/home/support/home_inspiration_actions_journey.dart';

void main() {
  patrolTest(
      'Home recommendation options open logging and persist Not interested with Undo',
      ($) => runHomeInspirationActionsJourney($.tester, artworkServer: true),
      tags: ['home']);
}
