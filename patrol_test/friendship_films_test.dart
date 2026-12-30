import 'package:patrol/patrol.dart';
import '../test/features/friendship_films/friendship_films_journey.dart';

void main() {
  patrolTest('Explore shared films, request approval and confirm a first watch',
      ($) => friendshipJourney($.tester));
}
