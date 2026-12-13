import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_for_you_carousel.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/recommendations/models/friend_endorsement.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/models/movie_short.dart';

const films = [
  MovieShort(
      id: 348,
      name: 'Alien',
      releaseDate: '1979-05-25',
      recommendationReasons: [
        'Because you enjoy science fiction',
        'A tense film for tonight.'
      ]),
  MovieShort(
      id: 120467,
      name: 'The Grand Budapest Hotel',
      releaseDate: '2014-03-07',
      recommendationReasons: [
        'From your comedy favourites',
        'An offbeat story and a distinctive world.'
      ]),
  MovieShort(id: 1368337, name: 'The Odyssey', recommendationReasons: []),
];

Widget frame(Widget child, {double scale = 1, bool light = false}) =>
    MaterialApp(
        theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(scale), disableAnimations: true),
            child: child!),
        home: Scaffold(
            body: SingleChildScrollView(
                padding: const EdgeInsets.all(16), child: child)));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
  });
  for (final size in [
    const Size(320, 568),
    const Size(393, 852),
    const Size(402, 874),
    const Size(430, 932),
    const Size(844, 390),
    const Size(834, 1194)
  ]) {
    for (final scale in [1.0, 2.0]) {
      for (final light in [false, true]) {
        testWidgets('Journal actions and paging fit $size/$scale/$light',
            (t) async {
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          final saved = <int>[],
              seen = <int>[],
              hidden = <int>[],
              opened = <int>[];
          await t.pumpWidget(frame(
              HomeForYouCarousel(
                  movies: films,
                  savedIds: const {348},
                  watchedIds: const {348},
                  onOpen: (m, _) => opened.add(m.id),
                  onSave: (m) => saved.add(m.id),
                  onSeen: (m, _) => seen.add(m.id),
                  onNotInterested: (m) => hidden.add(m.id)),
              scale: scale,
              light: light));
          await t.pumpAndSettle();
          expect(find.text('Picked from your taste'), findsNothing);
          expect(find.text('Log again'), findsOneWidget);
          expect(find.text('In your watchlist'), findsOneWidget);
          for (final movie in films) {
            final save = find.byKey(ValueKey('home-pick-save-${movie.id}'));
            for (var step = 0; save.evaluate().isEmpty && step < 3; step++) {
              final next = find.byTooltip('Next recommendation');
              expect(
                  t
                      .widget<IconButton>(find.byWidgetPredicate((w) =>
                          w is IconButton &&
                          w.tooltip == 'Next recommendation'))
                      .onPressed,
                  isNotNull);
              await t.ensureVisible(next);
              await t.pumpAndSettle();
              await t.tap(next);
              await t.pumpAndSettle();
            }
            expect(save, findsOneWidget);
            for (final (prefix, callback) in [
              ('save', saved),
              ('seen', seen),
              ('hide', hidden),
              ('details', opened)
            ]) {
              final button =
                  find.byKey(ValueKey('home-pick-$prefix-${movie.id}'));
              // Move the Home scroll only: aligning an inner action through
              // every ancestor can also page the horizontal recommendation.
              final element = t.element(button);
              final position =
                  Scrollable.of(element, axis: Axis.vertical).position;
              position.jumpTo((position.pixels +
                      t.getCenter(button).dy -
                      size.height / 2)
                  .clamp(position.minScrollExtent, position.maxScrollExtent));
              await t.pumpAndSettle();
              expect(t.getSize(button).height, greaterThanOrEqualTo(44));
              await t.tap(button);
              await t.pumpAndSettle();
              expect(callback.last, movie.id);
            }
            final card = find
                .ancestor(of: save, matching: find.byType(HomeForYouCard))
                .first;
            final poster =
                find.descendant(of: card, matching: find.byType(AspectRatio));
            expect(t.widget<AspectRatio>(poster).aspectRatio, 2 / 3);
            if (scale == 1 && size.width >= 360) {
              final title =
                  find.descendant(of: card, matching: find.text(movie.name));
              expect(t.getRect(poster).top, closeTo(t.getRect(title).top, .1),
                  reason: 'The whole poster starts alongside the title.');
            }
          }
          expect(saved, [348, 120467, 1368337]);
          expect(seen, saved);
          expect(hidden, saved);
          expect(opened, saved);
          expect(t.takeException(), isNull);
        });
      }
    }
  }

  testWidgets(
      'only selected cards expose keys; measurements and neighbours do not',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final keys = List.generate(3, (_) => GlobalKey());
    await t.pumpWidget(frame(HomeForYouCarousel(
        movies: films,
        cardKeys: keys,
        onOpen: (_, __) {},
        onSave: (_) {},
        onSeen: (_, __) {},
        onNotInterested: (_) {})));
    await t.pumpAndSettle();
    expect(keys[0].currentContext, isNotNull);
    expect(keys[1].currentContext, isNull);
    expect(keys[2].currentContext, isNull);
    await t.ensureVisible(find.byTooltip('Next recommendation'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Next recommendation'));
    await t.pumpAndSettle();
    expect(keys[0].currentContext, isNull);
    expect(keys[1].currentContext, isNotNull);
    expect(keys[2].currentContext, isNull);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'pending Save cannot write twice; saved styling and primary reason remain',
      (t) async {
    var saves = 0;
    await t.pumpWidget(frame(HomeForYouCarousel(
        movies: films,
        savedIds: const {348},
        pendingIds: const {348},
        onOpen: (_, __) {},
        onSave: (_) => saves++,
        onSeen: (_, __) {},
        onNotInterested: (_) {})));
    await t.pump();
    final save = find.byKey(const ValueKey('home-pick-save-348'));
    expect(t.widget<FilledButton>(save).onPressed, isNull);
    expect(find.text('Saving…'), findsOneWidget);
    expect(find.text('Because you enjoy science fiction'), findsOneWidget);
    expect(saves, 0);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'friend evidence keeps each border and respects movie score privacy',
      (t) async {
    final privacy = MovieRatingPrivacy(loadRatings: (_) async => {});
    privacy.userId = 'fictional-viewer';
    privacy.loaded = true;
    privacy.enabled = true;
    addTearDown(privacy.dispose);
    const movie = MovieShort(id: 348, name: 'Alien', friendEndorsements: [
      FriendEndorsement(
          userId: 'jo',
          username: 'Jo',
          action: 'recommendation',
          profileBadges: ['FOUNDER']),
      FriendEndorsement(
          userId: 'alex',
          username: 'Alex',
          action: 'rating',
          rating: 9,
          profileBadges: ['EARLY_ADOPTER']),
    ]);
    await t.pumpWidget(ChangeNotifierProvider<MovieRatingPrivacy>.value(
        value: privacy, child: frame(const HomeForYouCard(movie: movie))));
    await t.pumpAndSettle();
    expect(find.text('1 friend recommends'), findsOneWidget);
    expect(find.text('Alex rated this 9/10'), findsNothing);
    final avatar = t.widget<ProfileAvatarView>(find.byType(ProfileAvatarView));
    expect(avatar.profileBadges, ['FOUNDER']);
    expect(t.takeException(), isNull);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('loading has no actionable phantom recommendation at $scale',
        (t) async {
      await t.pumpWidget(frame(
          HomeForYouCarousel(
              movies: const [],
              loading: true,
              onOpen: (_, __) => fail('loading open'),
              onSave: (_) => fail('loading save'),
              onSeen: (_, __) => fail('loading log'),
              onNotInterested: (_) => fail('loading hide')),
          scale: scale));
      await t.pumpAndSettle();
      expect(find.byType(HomeForYouCard), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
      expect(t.takeException(), isNull);
    });
  }
}
