import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/models/movie_list_membership.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_list_detail/movie_list_members_strip.dart';

void main() {
  testWidgets('read-only public list never tells its viewer they can edit',
      (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: MovieListMembersStrip(
      membership: const MovieListMembership(
          id: 'public-list',
          name: 'Big-screen nights',
          ownerId: 'ellis',
          scope: 'PERSONAL',
          visibility: 'PUBLIC',
          members: [
            MovieListMember(
                id: 'ellis',
                username: 'Ellis',
                profileBadges: ['EARLY_ADOPTER']),
          ]),
      onTap: () {},
    ))));
    expect(find.text('View only'), findsOneWidget);
    expect(find.text('Only you can edit this list'), findsNothing);
    expect(t.takeException(), isNull);
  });
}
