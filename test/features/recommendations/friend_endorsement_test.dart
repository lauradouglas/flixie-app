import 'package:provider/provider.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/recommendations/models/friend_endorsement.dart';
import 'package:flixie_app/features/recommendations/presentation/friend_endorsement_row.dart';
import 'package:flixie_app/features/home/presentation/widgets/personalized_recommendation_card.dart';
import 'package:flixie_app/features/pick_for_us/models/pick_for_us_result.dart';
import 'package:flixie_app/features/pick_for_us/widgets/pick_result_card.dart';

class HiddenRatings extends MovieRatingPrivacy {
  @override
  bool hides(int? movieId, {bool isShow = false, String? ownerId}) => true;
}

void main() {
  test('Home JSON retains three real friends and their own borders', () {
    final evidence = [
      for (var i = 0; i < 4; i++)
        {
          'userId': 'fictional-$i',
          'username': 'Friend $i',
          'action': 'recommendation',
          'profileBadges': [i == 0 ? 'FOUNDER' : 'EARLY_ADOPTER']
        }
    ];
    final movie = MovieShort.fromJson(
        {'id': 348, 'title': 'Alien', 'friendEndorsements': evidence});
    expect(movie.friendEndorsements.map((e) => e.userId),
        ['fictional-0', 'fictional-1', 'fictional-2']);
    expect(
        MovieShort.fromJson(movie.toJson())
            .friendEndorsements
            .map((e) => e.profileBadges),
        [
          ['FOUNDER'],
          ['EARLY_ADOPTER'],
          ['EARLY_ADOPTER']
        ]);
  });
  test('exact evidence wording, optional defaults and JSON preserve badges',
      () {
    for (final entry in {
      'recommendation': 'Casey recommends this',
      'favourite': 'One of Casey’s favourites',
      'rating': 'Casey rated this 9/10',
    }.entries) {
      final movie = MovieShort.fromJson({
        'id': 348,
        'title': 'Alien',
        'friendEndorsements': [
          {
            'userId': 'fictional-casey',
            'username': 'Casey',
            'action': entry.key,
            if (entry.key == 'rating') 'rating': 9,
            'profileBadges': ['FOUNDER']
          }
        ]
      });
      expect(movie.friendEndorsements.single.text, entry.value);
      expect(
          MovieShort.fromJson(movie.toJson())
              .friendEndorsements
              .single
              .profileBadges,
          ['FOUNDER']);
    }
    expect(
        MovieShort.fromJson({'id': 348, 'title': 'Alien'}).friendEndorsements,
        isEmpty);
    expect(
        FriendEndorsement.parse([
          {'userId': 'casey', 'username': 'Casey', 'action': 'watched'}
        ]),
        isEmpty);
    expect(
        FriendEndorsement.parse([
          {
            'userId': 'casey',
            'username': 'Casey',
            'action': 'rating',
            'rating': 4
          }
        ]),
        isEmpty);
  });
  for (final size in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(1024, 768),
    const Size(740, 360)
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'Home and solo pick wrap friend evidence at $size scale $scale',
          (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        const evidence = FriendEndorsement(
            userId: 'fictional-casey',
            username: 'Casey With A Long Display Name',
            action: 'recommendation',
            profileBadges: ['FOUNDER']);
        const movie = MovieShort(
            id: 348,
            name: 'Alien',
            socialBoost: .02,
            recommendationReasons: ['Matches your taste for sci-fi'],
            friendEndorsements: [evidence]);
        for (final home in [true, false]) {
          await tester.pumpWidget(MaterialApp(
              theme: AppTheme.darkTheme,
              home: MediaQuery(
                  data: MediaQueryData(
                      size: size, textScaler: TextScaler.linear(scale)),
                  child: Scaffold(
                      body: SingleChildScrollView(
                          child: SizedBox(
                              width: size.width,
                              height: home ? 400 : null,
                              child: home
                                  ? PersonalizedRecommendationCard(
                                      movie: movie,
                                      reasons: movie.recommendationReasons,
                                      isBookmarked: false,
                                      isBookmarkUpdating: false,
                                      isPreviouslyWatched: false,
                                      onTap: () {},
                                      onBookmarkTap: () {},
                                      onMarkWatched: () {},
                                      onNotInterested: () {})
                                  : const PickResultCard(
                                      pick: PickForUsResult(movie, 117),
                                      solo: true)))))));
          await tester.pump();
          await tester.ensureVisible(find.text(evidence.text));
          expect(find.text(evidence.text).hitTestable(), findsOneWidget);
          expect(find.text('Matches your taste for sci-fi'), findsOneWidget);
          expect(
              tester
                  .widget<ProfileAvatarView>(find.byType(ProfileAvatarView))
                  .profileBadges,
              ['FOUNDER']);
          final text = tester.widget<Text>(find.text(evidence.text));
          expect(text.maxLines, isNull);
          expect(text.style?.fontSize, 14);
          expect(tester.takeException(), isNull);
        }
      });
    }
  }
  testWidgets(
      'rate-first preference hides the numeric rating without inventing a different action',
      (tester) async {
    final privacy = HiddenRatings();
    addTearDown(privacy.dispose);
    Future<void> show(String action) =>
        tester.pumpWidget(ChangeNotifierProvider<MovieRatingPrivacy>.value(
            value: privacy,
            child: MaterialApp(
                home: Scaffold(
                    body: FriendEndorsementRow(
                        movieId: 348,
                        evidence: FriendEndorsement(
                            userId: 'casey',
                            username: 'Casey',
                            action: action,
                            rating: action == 'rating' ? 9 : null))))));
    await show('rating');
    expect(find.text('Casey rated this 9/10'), findsNothing);
    expect(find.text('Casey recommends this'), findsNothing);
    await show('recommendation');
    expect(find.text('Casey recommends this'), findsOneWidget);
    await show('favourite');
    expect(find.text('One of Casey’s favourites'), findsOneWidget);
  });

  testWidgets('shared pick never adds arbitrary friend context',
      (tester) async {
    const movie = MovieShort(id: 1, name: 'Alien', friendEndorsements: [
      FriendEndorsement(userId: 'casey', username: 'Casey', action: 'favourite')
    ]);
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: PickResultCard(
                pick: PickForUsResult(movie, 117), solo: false))));
    expect(find.byType(FriendEndorsementRow), findsNothing);
  });
}
