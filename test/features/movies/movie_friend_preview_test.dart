import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/domain/movie_friend_groups.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_friends_section.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_social_opinions.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/models/movie_friend_activity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

const _friends = [
  MovieFriendActivity(
      userId: 'ada',
      username: 'Ada',
      onWatchlist: false,
      watched: true,
      favorited: true,
      rating: 10,
      recommended: true,
      watchCount: 3,
      profileBadges: ['FOUNDER']),
  MovieFriendActivity(
      userId: 'bob',
      username: 'Bob',
      onWatchlist: false,
      watched: true,
      favorited: false,
      rating: 10,
      recommended: true,
      reviewed: true),
  MovieFriendActivity(
      userId: 'cam',
      username: 'Cam',
      onWatchlist: true,
      watched: false,
      favorited: false,
      profileBadges: ['EARLY_ADOPTER']),
  MovieFriendActivity(
      userId: 'dan',
      username: 'Dan',
      onWatchlist: false,
      watched: false,
      favorited: false,
      rating: 8,
      recommended: false),
];

Widget _page(
        {List<MovieFriendActivity> friends = _friends,
        VoidCallback? onRate,
        double scale = 1}) =>
    MaterialApp(
        theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!),
        home: Scaffold(
            body: SingleChildScrollView(
                child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: MovieFriendsSection(
                        movieId: 42,
                        movieTitle: 'The Odyssey',
                        onRate: onRate,
                        activities: friends,
                        signedIn: true,
                        loading: false,
                        summaryLoaded: true,
                        hasSummary: true,
                        hasError: false,
                        onReload: () {})))));

Finder _sheet(Finder finder) =>
    find.descendant(of: find.byType(BottomSheet), matching: finder);
Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  test(
      'A varied set of scores groups each friend once and keeps unscored friends separate',
      () {
    final rows = [
      ..._friends,
      _friends.first,
      for (final n in [9, 7, 6, 1])
        MovieFriendActivity(
            userId: 'id$n',
            username: 'Friend $n',
            onWatchlist: false,
            watched: false,
            favorited: false,
            rating: n)
    ];
    final groups = MovieFriendGroups(rows, hideRatings: false);
    expect(groups.friends, hasLength(8));
    expect(groups.breakdown.map((g) => (g.low, g.high, g.friends.length)),
        [(9, 10, 3), (7, 8, 2), (1, 6, 2), (null, null, 1)]);
    expect(groups.tabs[FriendActivityTab.recommend], hasLength(2));
    expect(groups.tabs[FriendActivityTab.reviews], [_friends[1]]);
    final hidden = MovieFriendGroups(rows.reversed, hideRatings: true);
    expect(hidden.average, isNull);
    expect(hidden.breakdown, isEmpty);
    expect(hidden.friends.first.username, 'Ada');
  });

  testWidgets(
      'large group shows activities and opens a searchable score group on the same sheet',
      (tester) async {
    await tester.pumpWidget(_page(friends: [..._friends, _friends.first]));
    expect(find.text('View all 4'), findsOneWidget);
    expect(find.text('From 3 ratings'), findsOneWidget);
    expect(find.text('9.3 /10', findRichText: true), findsOneWidget);
    expect(find.text('2 recommend it'), findsOneWidget);
    expect(find.text('1 favourited it'), findsOneWidget);
    expect(find.text('1 rewatched it'), findsOneWidget);
    expect(find.text('On 1 watchlist'), findsOneWidget);
    expect(find.byType(MovieFriendOpinionRow), findsNothing);
    expect(
        tester
            .widgetList<ProfileAvatarView>(find.byType(ProfileAvatarView))
            .map((a) => a.profileBadges),
        containsAll([
          ['FOUNDER'],
          ['EARLY_ADOPTER']
        ]));
    await _tap(tester, find.text('See ratings'));
    expect(find.text('Friends’ ratings'), findsOneWidget);
    expect(find.text('The Odyssey · 3 ratings'), findsOneWidget);
    expect(find.text('Unrated'), findsOneWidget);
    await _tap(tester, find.text('10/10'));
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('The Odyssey · 2 friends'), findsOneWidget);
    expect(_sheet(find.textContaining('average')), findsNothing);
    expect(_sheet(find.byType(MovieFriendOpinionRow)), findsNWidgets(2));
    expect(_sheet(find.text('Dan')), findsNothing);
    await tester.enterText(find.byType(TextField), 'bOb');
    await tester.pumpAndSettle();
    expect(_sheet(find.text('Bob')), findsOneWidget);
    expect(_sheet(find.text('Ada')), findsNothing);
    await _tap(tester, find.byTooltip('Back to ratings'));
    await _tap(tester, find.text('Unrated'));
    expect(_sheet(find.text('Cam')), findsOneWidget);
    expect(_sheet(find.byType(MovieFriendOpinionRow)), findsOneWidget);
    await _tap(tester, find.text('All  4'));
    expect(_sheet(find.byType(MovieFriendOpinionRow)), findsNWidgets(4));
    await _tap(tester, find.byIcon(Icons.close_rounded));
    await _tap(tester, find.text('1 rewatched it'));
    expect(_sheet(find.text('Watched 3 times')), findsOneWidget);
    expect(_sheet(find.byType(MovieFriendOpinionRow)), findsOneWidget);
  });

  testWidgets(
      'rate first keeps activity available and only a confirmed rating unlocks scores',
      (tester) async {
    final privacy = MovieRatingPrivacy()
      ..userId = 'viewer'
      ..loaded = true
      ..enabled = true;
    addTearDown(privacy.dispose);
    var requests = 0;
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: privacy, child: _page(onRate: () => requests++)));
    expect(find.text('Ratings hidden'), findsOneWidget);
    expect(find.text('See ratings'), findsNothing);
    await _tap(tester, find.text('Rate it'));
    expect(requests, 1);
    expect(find.text('See ratings'), findsNothing);
    await _tap(tester, find.text('2 recommend it'));
    expect(_sheet(find.byType(MovieFriendOpinionRow)), findsNWidgets(2));
    expect(find.textContaining('/10', findRichText: true), findsNothing);
    expect(find.textContaining('average'), findsNothing);
    await _tap(tester, find.byIcon(Icons.close_rounded));
    privacy.ratingSaved('viewer', 42, 9);
    await tester.pumpAndSettle();
    await _tap(tester, find.text('See ratings'));
    expect(find.text('10/10'), findsOneWidget);
    privacy.syncUser('other');
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('10/10'), findsNothing);
    expect(find.text('Friends’ ratings'), findsNothing);
  });

  testWidgets(
      'watchlists without ratings show only activity and open the right people',
      (tester) async {
    await tester.pumpWidget(_page(
        friends: List.generate(
            48,
            (i) => MovieFriendActivity(
                userId: 'u$i',
                username: 'Person $i',
                watched: false,
                favorited: false,
                onWatchlist: true))));
    expect(find.text('No ratings yet'), findsOneWidget);
    expect(find.text('See ratings'), findsNothing);
    await _tap(tester, find.text('On 48 watchlists'));
    expect(_sheet(find.byType(MovieFriendOpinionRow)), findsNWidgets(30));
    await _tap(tester, find.text('Show more friends'));
    expect(_sheet(find.byType(MovieFriendOpinionRow)), findsNWidgets(48));
  });

  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(768, 1024)
  ]) {
    testWidgets('activity, scores and friends reflow at $size with large text',
        (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_page(scale: 2));
      await _tap(tester, find.text('See ratings'));
      await _tap(tester, find.text('10/10'));
      expect(_sheet(find.text('Bob')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
