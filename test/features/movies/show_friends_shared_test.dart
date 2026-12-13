import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_friends_section.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_social_opinions.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/models/show.dart';

void main() {
  testWidgets(
      'show friends reuse grouped film rows, badges and searchable sheet',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(
            body: ShowFriendsSection(
                showId: 1399,
                summary: TvShowFriendSummary(friendCount: 1, friends: [
                  TvShowFriend(
                      userId: 'fixture',
                      username: 'Maya',
                      profileBadges: ['FOUNDER'],
                      rating: 8,
                      onWatchlist: true)
                ])))));
    expect(find.byType(OpinionGroup), findsOneWidget);
    expect(find.text('8/10'), findsOneWidget);
    expect(tester.widget<OpinionRating>(find.byType(OpinionRating)).isShow,
        isTrue);
    expect(
        tester
            .widget<ProfileAvatarView>(find.byType(ProfileAvatarView))
            .profileBadges,
        ['FOUNDER']);
    await tester.tap(find.text('View all'));
    await tester.pumpAndSettle();
    expect(find.text('1 friend rated this show'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'missing');
    await tester.pumpAndSettle();
    expect(find.text('No matching friends'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
  });
}
