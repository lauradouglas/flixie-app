import 'package:patrol/patrol.dart';
import '../test/features/home/support/home_first_cards_journey.dart';

void main() {
  patrolTest(
      'Home first cards and Watched are ready before held background lists and details',
      ($) => homeFirstCardsJourney($.tester));
}
