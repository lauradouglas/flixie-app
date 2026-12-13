import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/home_friend_activity_selection.dart';
import 'package:flixie_app/features/home/presentation/models/home_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/compact_trending_carousel.dart';
import 'package:flixie_app/features/home/presentation/widgets/compact_trending_friends.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/models/friend_media_interaction.dart';
import 'package:flixie_app/models/movie_short.dart';

const people = [
  FriendMediaInteraction(
      userId: 'jo',
      username: 'Jo',
      onWatchlist: true,
      favourited: false,
      profileBadges: ['FOUNDER']),
  FriendMediaInteraction(
      userId: 'robin',
      username: 'Robin',
      onWatchlist: false,
      favourited: true,
      profileBadges: ['EARLY_ADOPTER']),
  FriendMediaInteraction(
      userId: 'alex',
      username: 'Alex',
      onWatchlist: true,
      favourited: true,
      profileBadges: ['VERIFIED']),
];
const films = [
  MovieShort(
      id: 348,
      name: 'Alien',
      releaseDate: 'Wed Oct 07 2026',
      voteAverage: 8.5,
      trailer: Trailer(key: 'fictional-trailer'),
      overview: 'Synopsis remains in details.'),
  MovieShort(
      id: 2,
      name: 'Spider-Man: Across the Spider-Verse',
      releaseDate: '2023-06-02'),
  MovieShort(id: 3, name: 'The Odyssey'),
];

Widget frame(Widget child, {double scale = 1, bool light = false}) =>
    MaterialApp(
        theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!),
        home: Scaffold(
            body: SingleChildScrollView(
                padding: const EdgeInsets.all(16), child: child)));

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets('empty friend footer stays vertically centred at $scale',
        (t) async {
      final activity = HomeSection<List<FriendMediaInteraction>>([]);
      addTearDown(activity.dispose);
      await t.pumpWidget(frame(
          SizedBox(
              width: 280,
              child: CompactTrendingFriends(
                  title: 'Alien', activity: activity, onRetry: () {})),
          scale: scale));
      await t.pumpAndSettle();
      final label = find.text('No friends’ watchlists or favourites yet');
      final footer = find.byType(CompactTrendingFriends);
      expect(
          t.getRect(label).center.dy, closeTo(t.getRect(footer).center.dy, .1));
      expect(t.takeException(), isNull);
    });
  }
  test('friend overlap retains both states, unique counts and each border', () {
    final selected = selectHomeFriendActivity([
      people.first,
      const FriendMediaInteraction(
          userId: 'jo', username: 'Jo', onWatchlist: false, favourited: true),
      people[1],
      const FriendMediaInteraction(
          userId: 'unused',
          username: 'Unused',
          onWatchlist: false,
          favourited: false),
    ]);
    expect(selected.map((p) => p.userId), ['jo', 'robin']);
    expect(selected.first.onWatchlist, isTrue);
    expect(selected.first.favourited, isTrue);
    expect(selected.first.profileBadges, ['FOUNDER']);
  });

  for (final spec in [
    (size: const Size(320, 568), scale: 1.0, light: false),
    (size: const Size(430, 932), scale: 1.0, light: true),
    (size: const Size(834, 1194), scale: 1.0, light: false),
    (size: const Size(844, 390), scale: 1.0, light: false),
    (size: const Size(320, 568), scale: 2.0, light: false),
    (size: const Size(834, 1194), scale: 2.0, light: true),
  ]) {
    testWidgets('compact split keeps actions and complete artwork at $spec',
        (t) async {
      await t.binding.setSurfaceSize(spec.size);
      addTearDown(() => t.binding.setSurfaceSize(null));
      final activity = HomeSection<List<FriendMediaInteraction>>(people);
      addTearDown(activity.dispose);
      var opened = 0, saved = 0, trailers = 0;
      final pages = <int>[];
      await t.pumpWidget(frame(
          CompactTrendingCarousel(
              movies: films,
              friendActivity: (_) => activity,
              posterImage: (_) =>
                  const AssetImage('assets/images/why-flixie-alien.jpg'),
              onDetails: (_) => opened++,
              onSave: (_) => saved++,
              onTrailer: (_) => trailers++,
              onPageChanged: pages.add),
          scale: spec.scale,
          light: spec.light));
      await t.pumpAndSettle();
      expect(find.text('7 Oct 2026'), findsOneWidget);
      expect(find.text('Synopsis remains in details.'), findsNothing);
      final image = t.widget<Image>(find.byType(Image).first);
      expect(image.fit, BoxFit.contain);
      final imageSize = t.getSize(find.byType(Image).first);
      expect(imageSize.height / imageSize.width, closeTo(1.5, .01));
      if (spec.scale == 1 && spec.size.height > 600) {
        expect(t.getSize(find.byType(PageView)).height, lessThan(300));
      }
      for (final action in [
        'Save Alien',
        'Trailer for Alien',
        'Details for Alien'
      ]) {
        await t.ensureVisible(find.byTooltip(action));
        await t.tap(find.byTooltip(action));
      }
      expect([saved, trailers, opened], [1, 1, 1]);
      final columns = spec.size.width - 32 >= 700 && spec.scale <= 1.4 ? 2 : 1;
      expect(find.text('2 on watchlist'), findsNWidgets(columns));
      expect(find.text('2 favourited'), findsNWidgets(columns));
      await t.ensureVisible(find.byType(PageView));
      final gesture = await t.startGesture(t.getCenter(find.byType(PageView)));
      await gesture.moveBy(Offset(-spec.size.width * .65, 0));
      await t.pump(const Duration(milliseconds: 500));
      final previous = t.getRect(find
          .byKey(ValueKey('compact-trending-card-${columns == 1 ? 348 : 2}')));
      final next = t.getRect(find
          .byKey(ValueKey('compact-trending-card-${columns == 1 ? 2 : 3}')));
      expect(next.left - previous.right, greaterThan(0),
          reason: 'Adjacent cards need visible breathing room during a swipe');
      await gesture.up();
      await t.pumpAndSettle();
      expect(pages, containsAllInOrder([0, columns]));
      expect(pages.last, columns,
          reason: 'One drag should settle on the next page');
      expect(
          find.text(columns == 2
              ? 'The Odyssey'
              : 'Spider-Man: Across the Spider-Verse'),
          findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets(
      'friends sheet preserves exact states and clears on account change',
      (t) async {
    final activity = HomeSection<List<FriendMediaInteraction>>(people);
    addTearDown(activity.dispose);
    var current = true;
    await t.pumpWidget(frame(CompactTrendingCarousel(
        movies: [films[0]],
        friendActivity: (_) => activity,
        isCurrent: () => current,
        onDetails: (_) {},
        onSave: (_) {},
        onTrailer: (_) {})));
    await t.pumpAndSettle();
    final summary = find.text('2 on watchlist');
    await t.ensureVisible(summary);
    await t.tap(summary);
    await t.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(
        find.descendant(of: sheet, matching: find.text('Jo')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('Robin')),
        findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('Alex')),
        findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('On watchlist')),
        findsNWidgets(2));
    expect(find.descendant(of: sheet, matching: find.text('Favourited')),
        findsNWidgets(2));
    final avatars = t.widgetList<ProfileAvatarView>(
        find.descendant(of: sheet, matching: find.byType(ProfileAvatarView)));
    expect(avatars.map((a) => a.profileBadges), [
      ['FOUNDER'],
      ['EARLY_ADOPTER'],
      ['VERIFIED']
    ]);
    expect(find.descendant(of: sheet, matching: find.byType(Divider)),
        findsNWidgets(2));
    current = false;
    activity.update(data: const [], loading: true);
    await t.pump();
    expect(find.text('This activity is no longer available.'), findsOneWidget);
    expect(find.text('Alex'), findsNothing);
    Navigator.of(t.element(sheet)).pop();
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(BottomSheet), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'pending save is disabled; friend failure retries and publishes counts',
      (t) async {
    final activity = HomeSection<List<FriendMediaInteraction>>(const []);
    activity.update(error: 'Offline');
    addTearDown(activity.dispose);
    var saves = 0, retries = 0;
    await t.pumpWidget(frame(CompactTrendingCarousel(
        movies: [films[0]],
        pendingIds: const {348},
        friendActivity: (_) => activity,
        onDetails: (_) {},
        onSave: (_) => saves++,
        onTrailer: (_) {},
        onFriendsRetry: (_) {
          retries++;
          activity.update(data: people, clearError: true);
        })));
    await t.pump();
    expect(
        t
            .widget<IconButton>(find.byWidgetPredicate(
                (w) => w is IconButton && w.tooltip == 'Save Alien'))
            .onPressed,
        isNull);
    expect(saves, 0);
    await t.tap(find.text('Retry friends’ activity'));
    await t.pump();
    expect(retries, 1);
    expect(find.text('2 on watchlist'), findsOneWidget);
    expect(find.text('2 favourited'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('empty loading state uses the compact split footprint',
      (t) async {
    await t.pumpWidget(frame(CompactTrendingCarousel(
        movies: const [],
        loading: true,
        onDetails: (_) {},
        onSave: (_) {},
        onTrailer: (_) {})));
    expect(find.byType(CompactTrendingSkeleton), findsOneWidget);
    expect(
        t.getSize(find.byType(CompactTrendingSkeleton)).height, lessThan(260));
    expect(t.takeException(), isNull);
  });
}
