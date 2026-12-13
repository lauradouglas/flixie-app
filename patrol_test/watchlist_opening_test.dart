import 'package:patrol/patrol.dart';
import '../test/features/watchlist/watchlist_opening_test.dart'
    show watchlistOpeningJourney;

void main() {
  patrolTest('saved titles open while favourites and diary are still loading',
      ($) async {
    await watchlistOpeningJourney($.tester);
  });
}
