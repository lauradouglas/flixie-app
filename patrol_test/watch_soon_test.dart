import 'package:patrol/patrol.dart';
import '../test/support/watch_soon_journey.dart';

void main() {
  patrolTest('Watch soon saves from Watchlist and clears from Home', ($) async {
    await watchSoonJourney($.tester);
  });
}
