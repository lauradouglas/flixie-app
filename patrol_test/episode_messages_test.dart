import 'package:patrol/patrol.dart';
import '../test/features/episode_messages/episode_messages_journey.dart';

void main() {
  patrolTest('Log the exact episode, read, reply and remove the watch',
      ($) => episodeJourney($.tester));
}
