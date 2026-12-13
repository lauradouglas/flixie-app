import 'package:patrol/patrol.dart';
import '../test/support/startup_handoff_journey.dart';

void main() {
  patrolTest('native session to Home handoff stays usable with held data',
      ($) async => startupHandoffJourney($.tester),
      tags: ['startup']);
}
