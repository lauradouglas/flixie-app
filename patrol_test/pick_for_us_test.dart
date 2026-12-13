import '../test/features/pick_for_us/group_availability_test.dart'
    show groupAvailabilityJourney;
import '../test/features/pick_for_us/pick_people_selection_test.dart'
    show friendSelectionJourney;
import 'package:patrol/patrol.dart';
import '../test/features/pick_for_us/people_baseline_test.dart'
    show viewerJourney;

void main() {
  patrolTest('Group viewing options support twelve people, filters and search',
      ($) async {
    await groupAvailabilityJourney($.tester);
  });
  patrolTest('Picker favourite selection collapses and can be edited',
      ($) async {
    await friendSelectionJourney($.tester);
  });
  patrolTest('Picker loads only selected viewers and reuses them', ($) async {
    await viewerJourney($.tester);
  });
}
