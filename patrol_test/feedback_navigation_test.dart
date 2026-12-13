// Preferences are isolated to this test app, matching the other Patrol fixtures.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'package:patrol/patrol.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../test/features/movies/title_cast_navigation_test.dart'
    show castReturnJourney;
import '../test/features/profile/favourite_removal_test.dart'
    show favouriteRemovalJourney;
import '../test/features/movies/movie_list_detail/movie_list_member_navigation_test.dart'
    show listMemberJourney;

void main() {
  for (final isShow in [false, true]) {
    patrolTest('${isShow ? 'TV' : 'Film'} cast and profile favourite editing',
        ($) async {
      SharedPreferences.setMockInitialValues({});
      await castReturnJourney($.tester, isShow: isShow);
      await favouriteRemovalJourney($.tester, shows: isShow);
    });
  }
  patrolTest('list member profiles return to their list', ($) async {
    SharedPreferences.setMockInitialValues({});
    await listMemberJourney($.tester);
  });
}
