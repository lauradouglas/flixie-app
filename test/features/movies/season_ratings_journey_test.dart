import 'package:flutter_test/flutter_test.dart';
import '../../support/season_ratings_journey.dart';

void main() {
  testWidgets(
      'show Ratings tab retries a save, preserves the overall rating and removes a season score',
      seasonRatingsJourney);
}
