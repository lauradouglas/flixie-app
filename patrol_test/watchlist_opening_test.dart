import 'package:patrol/patrol.dart';
import '../test/features/watchlist/watchlist_opening_test.dart'
    show watchlistOpeningJourney;

void main() {
  patrolTest('Watchlist waits for the final saved page before showing cards',
      ($) async {
    await watchlistOpeningJourney($.tester, paged: true);
  });
  patrolTest('saved titles open while favourites and diary are still loading',
      ($) async {
    await watchlistOpeningJourney($.tester);
  });
}
