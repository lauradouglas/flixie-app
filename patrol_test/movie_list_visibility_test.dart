import 'package:patrol/patrol.dart';
import '../test/features/movies/movie_list_detail/visibility_journey.dart';

void main() {
  patrolTest(
      'owner changes list visibility and returns to the updated overview',
      ($) => movieListVisibilityJourney($.tester));
}
