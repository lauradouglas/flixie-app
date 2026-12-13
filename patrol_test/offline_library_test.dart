import 'package:patrol/patrol.dart';
import '../test/features/offline_library/support/offline_library_journey.dart';

void main() {
  patrolTest(
      'Saved library survives a fresh controller, browses without network and clears across accounts',
      ($) => runOfflineLibraryJourney($.tester),
      tags: ['offline', 'library']);
}
