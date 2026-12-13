import 'package:patrol/patrol.dart';
import '../test/features/home/support/home_composition_journey.dart';

void main() {
  patrolTest('Home source tabs, film detail and picker remain reachable on iOS',
      ($) => runHomeCompositionJourney($.tester, artworkServer: true),
      tags: ['home']);
}
