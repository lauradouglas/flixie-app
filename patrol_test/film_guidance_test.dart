import 'package:patrol/patrol.dart';
import '../test/support/film_guidance_journey.dart';

void main() {
  patrolTest('First guidance, quiet save and personal Home diary', ($) async {
    await filmGuidanceJourney($.tester);
  });
}
