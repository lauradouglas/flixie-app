import 'package:patrol/patrol.dart';
import '../test/features/home/support/home_people_activity_journey.dart';

void main() {
  patrolTest(
      'Story cards: comments, review, spoiler reveal and profile navigation',
      ($) => runHomePeopleActivityJourney($.tester),
      tags: ['home']);
}
