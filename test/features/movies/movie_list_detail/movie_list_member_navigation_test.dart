import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_list_detail/movie_list_members_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_list_detail/movie_list_poster_card.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import '../../../../patrol_test/support/movie_list_detail_fixture.dart';
import '../../../support/api_fixture.dart';
import 'movie_list_page_test.dart' show members;

Future<void> listMemberJourney(WidgetTester tester) async {
  final api = MovieListDetailFixture();
  final auth = ListDetailAuth();
  final router = movieListFixtureRouter();
  useApiFixture(api.client);
  await tester.pumpWidget(movieListFixtureApp(auth, router));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Filter by contributor'));
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(
      of: find.byType(PopupMenuItem<String>),
      matching: find.text('@list-friend')));
  await tester.pumpAndSettle();
  await members(tester);
  final avatars = tester.widgetList<ProfileAvatarView>(find.descendant(
      of: find.byType(MovieListMembersSheet),
      matching: find.byType(ProfileAvatarView)));
  expect(
      avatars.every((a) => a.profileBadges.contains('EARLY_ADOPTER')), isTrue);
  await tester.tap(find.text('@list-friend').last);
  await tester.pumpAndSettle();
  expect(find.text('Profile list-friend'), findsOneWidget);
  expect(find.byType(MovieListMembersSheet), findsNothing);
  await tester.pageBack();
  await tester.pumpAndSettle();
  expect(
      tester
          .widgetList<MovieListPosterCard>(find.byType(MovieListPosterCard))
          .every((card) => card.entry.addedBy!.id == 'list-friend'),
      isTrue);
  await members(tester);
  // The avatar and name share the same profile action; the remove icon remains separate.
  final owner = find.ancestor(
      of: find.text('@list-owner').last, matching: find.byType(ListTile));
  await tester.tap(
      find.descendant(of: owner, matching: find.byType(ProfileAvatarView)));
  await tester.pumpAndSettle();
  expect(find.text('My profile'), findsOneWidget);
  await tester.pageBack();
  await tester.pumpAndSettle();
  expect(api.writes, isEmpty);
  expect(api.unexpected, isEmpty);
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox.shrink());
  router.dispose();
  auth.dispose();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets(
      'list member names and avatars open profiles and return to the filtered list',
      listMemberJourney);
}
