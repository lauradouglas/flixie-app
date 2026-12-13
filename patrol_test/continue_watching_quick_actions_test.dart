import 'package:patrol/patrol.dart';
import '../test/features/home/support/home_episode_quick_actions_journey.dart';

void main() {
  patrolTest(
      'Lower Home section logs the next episode, catches up five and restores with Undo',
      ($) => runHomeEpisodeQuickActionsJourney($.tester, lowerSection: true),
      tags: ['home', 'episodes']);
}
