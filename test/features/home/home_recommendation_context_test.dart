import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_for_you_carousel.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/recommendations/models/friend_endorsement.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/models/movie_short.dart';
import '../../support/film_guidance_fixture.dart';
import 'support/home_recommendation_context_fixture.dart';

Widget _frame(Widget child, {double scale = 1, bool light = false}) =>
    MaterialApp(
        theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!),
        home: Scaffold(
            body: SingleChildScrollView(
                padding: const EdgeInsets.all(16), child: child)));

Future<void> _closeSheet(WidgetTester t) async {
  Navigator.of(t.element(find.byType(BottomSheet))).pop();
  await t.pumpAndSettle();
}

class _Privacy extends MovieRatingPrivacy {
  _Privacy() {
    userId = 'fictional-viewer';
    loaded = true;
  }
  void hide(bool value) {
    enabled = value;
    notifyListeners();
  }
}

void main() {
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
  });
  for (final size in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(844, 390),
    const Size(834, 1194),
  ]) {
    for (final scale in [1.0, 2.0]) {
      for (final light in [false, true]) {
        testWidgets(
            'dense pick keeps context and actions reachable $size/$scale/$light',
            (t) async {
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          var opens = 0, saves = 0, seen = 0, hidden = 0;
          await t.pumpWidget(_frame(
              HomeForYouCard(
                  movie: denseRecommendation,
                  onOpen: () => opens++,
                  onSave: () => saves++,
                  onSeen: () => seen++,
                  onNotInterested: () => hidden++),
              scale: scale,
              light: light));
          await t.pumpAndSettle();
          expect(
              find.text('Matches your interest in spacecraft'), findsOneWidget);
          expect(find.text('2 friends recommend'), findsOneWidget);
          expect(find.text('Highly rated by movie fans'), findsNothing);
          expect(find.text('Because you enjoy Science Fiction'), findsNothing);
          final avatars =
              t.widgetList<ProfileAvatarView>(find.byType(ProfileAvatarView));
          expect(avatars.map((a) => a.profileBadges), [
            ['FOUNDER'],
            ['EARLY_ADOPTER']
          ]);
          expect(avatars.map((a) => a.fallbackText), ['J', 'R']);
          final why = find.byKey(const ValueKey('home-pick-why-348'));
          await t.ensureVisible(why);
          expect(t.getSize(why).height, greaterThanOrEqualTo(44));
          await t.tap(why);
          await t.pumpAndSettle();
          final sheet = find.byType(BottomSheet);
          for (final reason in denseRecommendation.recommendationReasons) {
            final item =
                find.descendant(of: sheet, matching: find.text(reason));
            expect(item, findsOneWidget);
            await t.ensureVisible(item);
          }
          for (final evidence in denseRecommendation.friendEndorsements) {
            final row = find.text(evidence.text);
            expect(row, findsOneWidget);
            await t.ensureVisible(row);
            expect(row.hitTestable(), findsOneWidget);
          }
          expect(opens, 0);
          expect(saves, 0);
          await _closeSheet(t);
          final friends = find.byKey(const ValueKey('home-pick-friends-348'));
          await t.ensureVisible(friends);
          await t.tap(friends);
          await t.pumpAndSettle();
          expect(find.text('From your friends'), findsOneWidget);
          expect(opens, 0);
          await _closeSheet(t);
          for (final prefix in ['save', 'seen', 'hide', 'details']) {
            final action = find.byKey(ValueKey('home-pick-$prefix-348'));
            await t.ensureVisible(action);
            expect(t.getSize(action).height, greaterThanOrEqualTo(44));
            await t.tap(action);
          }
          expect((opens, saves, seen, hidden), (1, 1, 1, 1));
          expect(t.takeException(), isNull);
        });
      }
    }
  }

  for (final spec in [
    ('recommendation', 'recommendation', '2 friends recommend'),
    ('favourite', 'favourite', '2 friends favourited'),
    ('rating', 'rating', '2 friends rated'),
    ('recommendation', 'rating', 'From 2 friends'),
  ]) {
    testWidgets('friend summary preserves evidence type ${spec.$1}/${spec.$2}',
        (t) async {
      final movie = MovieShort(id: 348, name: 'Alien', friendEndorsements: [
        FriendEndorsement(
            userId: 'a', username: 'Jamie', action: spec.$1, rating: 9),
        FriendEndorsement(
            userId: 'b', username: 'Robin', action: spec.$2, rating: 8),
      ]);
      await t.pumpWidget(_frame(HomeForYouCard(movie: movie)));
      await t.pumpAndSettle();
      expect(find.text(spec.$3), findsOneWidget);
      await t.tap(find.text(spec.$3));
      await t.pumpAndSettle();
      for (final item in movie.friendEndorsements) {
        expect(find.text(item.text), findsOneWidget);
      }
      expect(t.takeException(), isNull);
    });
  }

  for (final count in [1, 2, 3, 4]) {
    testWidgets(
        'up to three overlapping friends sit below Why this pick ($count)',
        (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final movie = recommendationWithFriends(count);
      var opened = false;
      await t.pumpWidget(_frame(HomeForYouCard(
          movie: movie,
          posterImage: const AssetImage('assets/images/why-flixie-alien.jpg'),
          onOpen: () => opened = true)));
      await t.pumpAndSettle();
      final avatars = find.byType(ProfileAvatarView);
      final visible = count > 3 ? 3 : count;
      expect(avatars, findsNWidgets(visible));
      final first = t.getRect(avatars.first);
      final why = t.getRect(find.byKey(const ValueKey('home-pick-why-348')));
      final poster = t.getRect(find.byType(AspectRatio).first);
      expect(first.left, greaterThan(poster.right));
      expect(first.top, greaterThanOrEqualTo(why.bottom));
      for (var i = 1; i < visible; i++) {
        final previous = t.getRect(avatars.at(i - 1));
        final current = t.getRect(avatars.at(i));
        expect(current.top, closeTo(previous.top, 1));
        expect(current.left, greaterThan(previous.left));
        expect(current.left, lessThan(previous.right));
      }
      expect(
          t.widgetList<ProfileAvatarView>(avatars).map((a) => a.profileBadges),
          movie.friendEndorsements.take(3).map((e) => e.profileBadges));
      final summary =
          '$count ${count == 1 ? 'friend recommends' : 'friends recommend'}';
      expect(find.text(summary), findsOneWidget);
      expect(t.getRect(find.text(summary)).top,
          greaterThan(t.getRect(avatars.last).bottom));
      final friends = find.byKey(const ValueKey('home-pick-friends-348'));
      expect(t.getSize(friends).height, greaterThanOrEqualTo(44));
      await t.tap(friends);
      await t.pumpAndSettle();
      expect(opened, isFalse);
      for (final person in movie.friendEndorsements) {
        expect(find.text(person.text), findsOneWidget);
      }
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('duplicate evidence does not invent a second friend or reason',
      (t) async {
    const movie = MovieShort(id: 348, name: 'Alien', recommendationReasons: [
      'Matches your taste',
      ' Matches your taste ',
      '',
    ], friendEndorsements: [
      FriendEndorsement(
          userId: 'a', username: 'Jamie', action: 'recommendation'),
      FriendEndorsement(
          userId: 'a', username: 'Jamie', action: 'recommendation'),
    ]);
    await t.pumpWidget(_frame(const HomeForYouCard(movie: movie)));
    await t.pumpAndSettle();
    expect(find.text('1 friend recommends'), findsOneWidget);
    expect(find.byType(ProfileAvatarView), findsOneWidget);
    expect(find.text('Why this pick'), findsNothing);
    await t.tap(find.text('1 friend recommends'));
    await t.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('Matches your taste')),
        findsOneWidget);
    expect(find.text('Jamie recommends this'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'score privacy updates both the summary and an open context sheet',
      (t) async {
    final privacy = _Privacy()..hide(true);
    addTearDown(privacy.dispose);
    const movie = MovieShort(id: 348, name: 'Alien', friendEndorsements: [
      FriendEndorsement(
          userId: 'a',
          username: 'Jamie',
          action: 'recommendation',
          profileBadges: ['FOUNDER']),
      FriendEndorsement(
          userId: 'b',
          username: 'Robin',
          action: 'rating',
          rating: 9,
          profileBadges: ['EARLY_ADOPTER']),
      FriendEndorsement(
          userId: 'c',
          username: 'Alex',
          action: 'recommendation',
          profileBadges: ['OG_USER']),
    ]);
    await t.pumpWidget(ChangeNotifierProvider<MovieRatingPrivacy>.value(
        value: privacy, child: _frame(const HomeForYouCard(movie: movie))));
    await t.pumpAndSettle();
    expect(find.text('2 friends recommend'), findsOneWidget);
    expect(find.text('From 2 friends'), findsNothing);
    expect(find.text('From 3 friends'), findsNothing);
    expect(find.byType(ProfileAvatarView), findsNWidgets(2));
    await t.tap(find.text('2 friends recommend'));
    await t.pumpAndSettle();
    expect(find.text('Robin rated this 9/10'), findsNothing);
    privacy.hide(false);
    await t.pumpAndSettle();
    expect(find.text('From 3 friends'), findsOneWidget);
    expect(find.text('Robin rated this 9/10'), findsOneWidget);
    privacy.hide(true);
    await t.pumpAndSettle();
    expect(find.text('Robin rated this 9/10'), findsNothing);
    expect(find.text('2 friends recommend'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'an open context sheet hides the old viewer’s evidence on account change',
      (t) async {
    final auth = GuidanceAuth();
    await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: _frame(const HomeForYouCard(movie: denseRecommendation))));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('home-pick-why-348')));
    await t.pumpAndSettle();
    expect(find.text(denseRecommendation.friendEndorsements.first.text),
        findsOneWidget);
    auth.select(guideUser('another-viewer'));
    await t.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(find.descendant(of: sheet, matching: find.text('From your friends')),
        findsNothing);
    expect(find.text(denseRecommendation.friendEndorsements.first.text),
        findsNothing);
    expect(find.textContaining('Return to Home'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    auth.dispose();
  });

  testWidgets(
      'hidden rating-only evidence does not leave a friend count or row',
      (t) async {
    final privacy = _Privacy()..hide(true);
    addTearDown(privacy.dispose);
    const movie = MovieShort(id: 348, name: 'Alien', friendEndorsements: [
      FriendEndorsement(
          userId: 'a', username: 'Jamie', action: 'rating', rating: 9),
      FriendEndorsement(
          userId: 'b', username: 'Robin', action: 'rating', rating: 8),
    ]);
    await t.pumpWidget(ChangeNotifierProvider<MovieRatingPrivacy>.value(
        value: privacy, child: _frame(const HomeForYouCard(movie: movie))));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-pick-friends-348')), findsNothing);
    expect(find.byType(ProfileAvatarView), findsNothing);
    expect(find.text('2 friends rated'), findsNothing);
    expect(find.text('Why this pick'), findsNothing);
    expect(t.takeException(), isNull);
  });
}
