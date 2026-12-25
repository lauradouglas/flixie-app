import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_community_preview.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'support/home_activity_fixture.dart';
import 'package:flixie_app/features/home/presentation/models/home_activity_presentation.dart';

void main() {
  test('list previews retain four distinct supplied artwork paths', () {
    final content = HomeActivityPresentation(
        activityFixture(ActivityListType.movieListAdded, posters: [
      '/alien',
      '',
      '/alien',
      '/odyssey',
      '/spider',
      '/romulus',
      '/fifth'
    ]));
    expect(content.listPosters, ['/alien', '/odyssey', '/spider', '/romulus']);
  });
  test('show milestones retain progress, the show and the author border', () {
    ActivityListItem progress(int season, int episode) =>
        ActivityListItem.fromJson({
          'type': 'show_progress',
          'id': 'step',
          'userId': 'jamie',
          'showId': 15621,
          'show': {'title': 'The Newsroom'},
          'profileBadges': ['FOUNDER'],
          'seasonNumber': season,
          'episodeNumber': episode,
        }).copyWith();
    expect(HomeActivityPresentation(progress(1, 1)).label, 'Started watching');
    final update = HomeActivityPresentation(progress(2, 4));
    expect(update.label, 'Got to season 2, episode 4');
    expect(update.title, 'The Newsroom');
    expect(update.item.profileBadges, ['FOUNDER']);
    expect(progress(0, 3).episodeProgress, isNull);
  });
  const labels = {
    ActivityListType.showProgress: 'Updated viewing progress',
    ActivityListType.movieWatchlist: 'Added to watchlist',
    ActivityListType.showWatchlist: 'Added to watchlist',
    ActivityListType.movieWatched: 'Logged a watch',
    ActivityListType.showWatched: 'Marked a show watched',
    ActivityListType.favoriteMovie: 'Added to favourites',
    ActivityListType.favoriteShow: 'Added to favourites',
    ActivityListType.favoritePerson: 'Added to favourites',
    ActivityListType.movieRating: 'Rated a film',
    ActivityListType.showRating: 'Rated a show',
    ActivityListType.movieReview: 'Reviewed a film',
    ActivityListType.showReview: 'Reviewed a show',
    ActivityListType.watchRequestSent: 'Sent a Watch Plan invitation',
    ActivityListType.watchRequestAccepted: 'Accepted a Watch Plan',
    ActivityListType.movieListAdded: 'Added 2 titles to a list',
    ActivityListType.watchRequest: 'Shared a Watch Plan',
    ActivityListType.unknown: 'Shared an update',
  };
  Widget app(ActivityListItem item,
          {double scale = 1,
          VoidCallback? onOpen,
          VoidCallback? onProfile,
          VoidCallback? onComments}) =>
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
                      child: HomeCommunityPreview(
                          item: item,
                          onOpen: onOpen ?? () {},
                          onComments: onComments,
                          onProfile: onProfile ?? () {})))));
  for (final size in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(844, 390),
    const Size(834, 1194)
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'People first activity types fit $size/$scale and preserve actions',
          (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        for (final entry in labels.entries) {
          var opens = 0, profiles = 0;
          final item = activityFixture(entry.key, longName: true);
          await t.pumpWidget(app(item,
              scale: scale,
              onOpen: () => opens++,
              onProfile: () => profiles++));
          await t.pump();
          expect(find.text(entry.value), findsOneWidget,
              reason: entry.key.name);
          expect(find.text('PRIVATE DIARY NOTE'), findsNothing);
          expect(
              t
                  .widget<ProfileAvatarView>(find.byType(ProfileAvatarView))
                  .profileBadges,
              ['EARLY_ADOPTER']);
          await t.ensureVisible(find.text(item.username));
          await t.pump();
          await t.tap(find.text(item.username));
          expect(profiles, 1);
          expect(opens, 0);
          final button = find.byType(TextButton).last;
          await t.ensureVisible(button);
          await t.pump();
          await t.tap(button);
          expect(opens, 1);
          expect(t.takeException(), isNull, reason: entry.key.name);
        }
      });
    }
  }
  testWidgets(
      'reviews withhold spoiler titles and bodies while keeping Read review',
      (t) async {
    var opens = 0;
    await t.pumpWidget(app(
        activityFixture(ActivityListType.movieReview, spoilers: true),
        onOpen: () => opens++));
    expect(find.text('Contains spoilers'), findsOneWidget);
    expect(find.text('An unforgettable watch'), findsNothing);
    expect(find.textContaining('The atmosphere'), findsNothing);
    await t.tap(find.text('Read review'));
    expect(opens, 1);
    await t.pumpWidget(app(activityFixture(ActivityListType.movieReview)));
    expect(find.text('An unforgettable watch'), findsOneWidget);
    expect(find.textContaining('so much more'), findsOneWidget,
        reason: 'The preview uses the review body rather than one sentence.');
    expect(find.textContaining('“The atmosphere'), findsNothing);
  });
  testWidgets(
      'rating privacy hides film scores but does not fabricate save/favourite ratings',
      (t) async {
    final privacy = MovieRatingPrivacy()
      ..userId = 'viewer'
      ..loaded = true
      ..enabled = true;
    addTearDown(privacy.dispose);
    Future<void> show(ActivityListType type) =>
        t.pumpWidget(ChangeNotifierProvider.value(
            value: privacy, child: app(activityFixture(type, rating: 8.5))));
    await show(ActivityListType.movieRating);
    expect(find.text('8.5/10'), findsNothing);
    expect(find.text('Rate to see score'), findsOneWidget);
    await show(ActivityListType.showRating);
    expect(find.text('8.5/10'), findsOneWidget);
    for (final type in [
      ActivityListType.movieWatchlist,
      ActivityListType.favoriteMovie,
      ActivityListType.favoritePerson
    ]) {
      await show(type);
      expect(find.byIcon(Icons.star_rounded), findsNothing);
      expect(find.text('Rate to see score'), findsNothing);
    }
  });
  testWidgets('rewatch and merged rating use supplied evidence and real date',
      (t) async {
    await t.pumpWidget(app(activityFixture(ActivityListType.movieWatched,
        rating: 8, rewatch: true, watchLogged: true)));
    expect(find.text('Watched again and rated'), findsOneWidget);
    expect(find.text('3 Apr 2026 · Watch 3'), findsOneWidget);
    await t.pumpWidget(app(activityFixture(ActivityListType.movieRating,
        rating: 8, watchLogged: true)));
    expect(find.text('Watched and rated'), findsOneWidget);
  });
  testWidgets('removed activity never renders a profile, score or review body',
      (t) async {
    await t.pumpWidget(
        app(activityFixture(ActivityListType.movieReview, removed: true)));
    expect(find.byType(ProfileAvatarView), findsNothing);
    expect(find.text('Read review'), findsNothing);
  });

  test(
      'posting time uses createdAt, not the watch date; invalid/future times are omitted',
      () {
    final now = DateTime.utc(2026, 11, 12, 15);
    final watched = HomeActivityPresentation(activityFixture(
        ActivityListType.movieWatched,
        rewatch: true,
        createdAt: '2026-11-12T13:00:00Z'));
    expect(watched.postedAgo(now), '2h ago');
    for (final raw in ['', 'invalid', '2026-11-13T13:00:00Z']) {
      expect(
          HomeActivityPresentation(
                  activityFixture(ActivityListType.movieRating, createdAt: raw))
              .postedAgo(now),
          isNull);
    }
  });

  testWidgets(
      'review excerpt spans the body below larger full portrait artwork',
      (t) async {
    const size = Size(320, 568);
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final item = activityFixture(ActivityListType.movieReview);
    await t.pumpWidget(app(item));
    final media =
        t.getRect(find.byKey(ValueKey('home-story-media-${item.id}')));
    final review =
        t.getRect(find.byKey(ValueKey('home-story-review-${item.id}')));
    final art = t.getSize(find.byKey(ValueKey('home-story-art-${item.id}')));
    expect(review.width, closeTo(media.width, .1));
    expect(review.top, greaterThan(media.bottom));
    expect(art.width, greaterThanOrEqualTo(70));
    expect(art.height / art.width, closeTo(1.5, .001));
    expect(
        find.textContaining('The atmosphere stays with you.'), findsOneWidget);
  });

  testWidgets(
      'supplied comments have their own action; unknown/zero counts stay absent',
      (t) async {
    var posts = 0, comments = 0;
    await t.pumpWidget(app(
        activityFixture(ActivityListType.movieReview, commentCount: 2),
        onOpen: () => posts++,
        onComments: () => comments++));
    await t.tap(find.text('2 comments'));
    expect(comments, 1);
    expect(posts, 0);
    await t.tap(find.text('Read review'));
    expect(posts, 1);
    for (final count in [null, 0, -1]) {
      await t.pumpWidget(app(
          activityFixture(ActivityListType.movieRating, commentCount: count),
          onComments: () => comments++));
      expect(find.byIcon(Icons.mode_comment_outlined), findsNothing);
    }
  });

  testWidgets(
      'list stories use supplied descriptions and four distinct full posters',
      (t) async {
    await t.pumpWidget(app(activityFixture(ActivityListType.movieListAdded,
        listDescription:
            'For quiet film nights. Find the complete list inside.',
        posters: ['/alien', '/odyssey', '/spider', '/romulus'])));
    expect(find.text('For quiet film nights.'), findsOneWidget);
    expect(find.byType(AspectRatio), findsNWidgets(4));
    for (final element in find.byType(AspectRatio).evaluate()) {
      final size = t.getSize(find.byWidget(element.widget));
      expect(size.height / size.width, closeTo(1.5, .001));
    }
    expect(find.text('Open list'), findsOneWidget);
  });
}
