import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_lists/movie_list_grid_card.dart';
import '../../../../patrol_test/support/movie_list_detail_fixture.dart';
import '../../../support/api_fixture.dart';

/// Real overview/detail navigation with fictional Alien/Odyssey film/TV data.
Future<void> movieListVisibilityJourney(WidgetTester tester) async {
  final api = MovieListDetailFixture();
  final auth = ListDetailAuth();
  final router = movieListFixtureRouter(startAtOverview: true);
  addTearDown(auth.dispose);
  addTearDown(router.dispose);
  useApiFixture(api.client);
  await tester.pumpWidget(movieListFixtureApp(auth, router));
  await tester.pumpAndSettle();
  expect(
      tester
          .widget<MovieListGridCard>(find.byType(MovieListGridCard))
          .list
          .visibility,
      'FRIENDS');
  await tester.tap(find.text('Fixture collection'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('List actions'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Change visibility'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Public'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Save'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Back'));
  await tester.pumpAndSettle();
  final list =
      tester.widget<MovieListGridCard>(find.byType(MovieListGridCard)).list;
  expect(list.visibility, 'PUBLIC');
  expect(list.itemCount, 3);
  expect(list.collaborators.first.profileBadges, ['EARLY_ADOPTER']);
  expect(api.visibilityWrites, [
    {'visibility': 'PUBLIC'}
  ]);
  expect(api.calls.where((call) => call == 'GET /users/list-owner/lists'),
      hasLength(2));
  expect(api.unexpected, isEmpty);
}
