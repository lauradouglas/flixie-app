import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/models/home_watch_plan_state.dart';
import 'package:flixie_app/features/home/presentation/widgets/greeting_header.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_cinema_rail.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_spotlight_carousel.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/recommendations/models/friend_endorsement.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watch_request.dart';

void main() {
  testWidgets(
      'today’s confirmed plan opens from the greeting and date-only plans omit the time',
      (t) async {
    final now = DateTime(2026, 12, 29, 9);
    final opened = <String>[];
    Future<void> show({bool dateOnly = false}) async {
      final plan = WatchRequest(
          id: 'fixture',
          requesterId: 'friend',
          recipientId: 'me',
          status: 'accepted',
          type: 'MOVIE_WATCH_REQUEST',
          scheduleStatus: 'AGREED',
          hasCurrentUserAccepted: true,
          location: 'Cinema',
          requester: const WatchRequestUser(id: 'friend', username: 'Sophie'),
          scheduledDateOnly: dateOnly,
          scheduledFor: dateOnly
              ? DateTime.utc(2026, 12, 29)
              : DateTime(2026, 12, 29, 20),
          movie: const WatchRequestMovieDetails(id: 329865, title: 'Arrival'));
      final state = selectHomeWatchPlanState([plan], 'me', now: now)!;
      expect(state.type, HomeWatchPlanStateType.today);
      await t.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
              body: HomeGreeting(
                  name: 'Casey',
                  viewerId: 'me',
                  today: state,
                  attention: 0,
                  onPlans: () => opened.add(state.route),
                  newViewer: false))));
    }

    await show();
    expect(find.textContaining('Tonight, '), findsOneWidget);
    await t.tap(find.textContaining('Arrival with Sophie'));
    expect(opened, ['/watch-requests/fixture']);
    await show(dateOnly: true);
    expect(find.text('Today · Arrival with Sophie'), findsOneWidget);
  });

  for (final (width, scale) in [(320.0, 2.0), (402.0, 1.0), (720.0, 1.3)]) {
    testWidgets(
        'rating privacy protects both the cinema score and signed-in friend evidence at $width/$scale',
        (t) async {
      final privacy = MovieRatingPrivacy()
        ..userId = 'viewer'
        ..loaded = true
        ..enabled = true;
      addTearDown(privacy.dispose);
      const movie = MovieShort(
          id: 348,
          name: 'Alien',
          releaseDate: '1979-05-25',
          voteAverage: 8.24,
          recommendationReasons: [
            'Because you gave Arrival 9/10.',
            'One of your favourite genres'
          ],
          friendEndorsements: [
            FriendEndorsement(
                userId: 'friend',
                username: 'Sophie',
                action: 'rating',
                rating: 9,
                profileBadges: ['FOUNDER'])
          ]);
      final opened = <int>[];
      await t.pumpWidget(ChangeNotifierProvider<MovieRatingPrivacy>.value(
          value: privacy,
          child: MaterialApp(
              theme: AppTheme.darkTheme,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!),
              home: Scaffold(
                  body: SingleChildScrollView(
                      child: SizedBox(
                          width: width,
                          child: Column(children: [
                            HomeSpotlightCarousel(
                                movies: const [
                                  movie,
                                  MovieShort(id: 2, name: 'The Odyssey')
                                ],
                                isRewatch: (_) => false,
                                onDetails: (_) {},
                                onMore: (_) {},
                                onWatch: (_) {},
                                onSave: (_) {}),
                            HomeCinemaRail(
                                movies: const [movie],
                                onDetails: (m) => opened.add(m.id)),
                          ])))))));
      await t.pumpAndSettle();
      expect(find.text('9/10'), findsNothing);
      expect(find.text('8.2/10'), findsNothing);
      expect(find.text('Sophie'), findsNothing);
      privacy.ratingSaved('other-viewer', 348, 8);
      await t.pumpAndSettle();
      expect(find.text('9/10'), findsNothing);
      privacy.ratingSaved('viewer', 348, 8);
      await t.pumpAndSettle();
      expect(find.text('9/10'), findsOneWidget);
      expect(
          t
              .widget<ProfileAvatarView>(find.byType(ProfileAvatarView))
              .profileBadges,
          ['FOUNDER']);
      await t.ensureVisible(find.text('9/10'));
      await t.tap(find.text('9/10'));
      await t.pumpAndSettle();
      expect(find.text('One of your favourite genres'), findsOneWidget);
      Navigator.of(t.element(find.byType(BottomSheet))).pop();
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('8.2/10'));
      await t.tap(find.text('8.2/10'));
      expect(opened, [348]);
      expect(t.takeException(), isNull);
    });
  }
}
