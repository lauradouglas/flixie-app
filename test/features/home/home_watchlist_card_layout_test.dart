import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/models/home_watchlist_pick.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_watchlist_film_card.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

const _picks = [
  HomeWatchlistPick(WatchlistMovieDetails(id: 348, title: 'Alien'),
      HomeWatchlistKind.included,
      provider: 'Netflix'),
  HomeWatchlistPick(WatchlistMovieDetails(id: 1368337, title: 'The Odyssey'),
      HomeWatchlistKind.cinema),
  HomeWatchlistPick(
      WatchlistMovieDetails(
          id: 634649, title: 'Spider-Man: Across the Spider-Verse'),
      HomeWatchlistKind.free),
];

Widget _frame(Widget child, {double scale = 1, bool light = false}) =>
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
    const Size(430, 932),
    const Size(844, 390),
    const Size(834, 1194),
  ]) {
    for (final scale in [1.0, 2.0]) {
      for (final light in [false, true]) {
        testWidgets('loading reserves scaled card copy at $size/$scale/$light',
            (t) async {
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          await t.pumpWidget(_frame(
              HomeWatchlistFilmRail(
                  picks: const [],
                  loading: true,
                  onOpen: (_) => fail('Loading cannot open a film'),
                  onShowtimes: (_) => fail('Loading cannot open showtimes')),
              scale: scale,
              light: light));
          await t.pumpAndSettle();
          final loadingHeight =
              t.getSize(find.byType(HomeWatchlistFilmRail)).height;
          expect(find.text('Title'), findsNothing);
          expect(find.text('Free to watch'), findsNothing);
          expect(find.text('Watch options'), findsNothing);
          final semantics = t.ensureSemantics();
          try {
            expect(find.bySemanticsLabel('Loading your watchlist'),
                findsOneWidget);
            expect(
                find.bySemanticsLabel(
                    RegExp('Title|Free to watch|Watch options')),
                findsNothing);
          } finally {
            semantics.dispose();
          }
          await t.pumpWidget(_frame(
              HomeWatchlistFilmRail(picks: const [
                HomeWatchlistPick(
                    WatchlistMovieDetails(id: 348, title: 'Alien'),
                    HomeWatchlistKind.free)
              ], onOpen: (_) {}, onShowtimes: (_) {}),
              scale: scale,
              light: light));
          await t.pumpAndSettle();
          expect(t.getSize(find.byType(HomeWatchlistFilmRail)).height,
              closeTo(loadingHeight, .1));
          expect(find.text('Alien'), findsOneWidget);
          expect(find.text('Free to watch'), findsOneWidget);
          expect(t.takeException(), isNull);
        });
      }
    }
    for (final scale in [1.0, 2.0]) {
      for (final light in [false, true]) {
        testWidgets(
            'poster cards use tallest content and compact action gaps at $size/$scale/$light',
            (t) async {
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          await t.pumpWidget(_frame(
              HomeWatchlistFilmRail(
                  picks: _picks, onOpen: (_) {}, onShowtimes: (_) {}),
              scale: scale,
              light: light));
          await t.pumpAndSettle();
          final cards = find.byType(HomeWatchlistFilmCard);
          final sizes = [for (var i = 0; i < 3; i++) t.getSize(cards.at(i))];
          expect(sizes.map((s) => s.height).toSet(), hasLength(1),
              reason:
                  'The offscreen longest title also sets the shared height');
          expect(t.getSize(find.text(_picks.last.movie.title)).height,
              greaterThan(t.getSize(find.text('Alien')).height));
          for (var i = 0; i < 3; i++) {
            final pick = _picks[i];
            final title = t.getRect(find.text(pick.movie.title));
            final availability = t.getRect(find.text(pick.availabilityTitle));
            final action = t.getRect(
                find.byKey(ValueKey('home-availability-${pick.movie.id}')));
            expect(availability.top - title.bottom, closeTo(4, .1));
            expect(action.top - availability.bottom, closeTo(4, .1));
            expect(action.height, greaterThanOrEqualTo(44));
            expect(t.getRect(cards.at(i)).bottom - action.bottom,
                greaterThanOrEqualTo(11.9));
            // Full 2:3 poster slot remains identical with missing artwork.
            final poster = find.descendant(
                of: cards.at(i),
                matching: find.byWidgetPredicate((w) =>
                    w is SizedBox &&
                    w.width == sizes[i].width &&
                    w.height == sizes[i].width * 1.5));
            expect(poster, findsOneWidget);
          }
          expect(t.takeException(), isNull);

          // Compare with unconstrained cards: no fixed height, title reservation
          // or spacer may inflate the rail above the largest natural content.
          await t.pumpWidget(_frame(
              Column(children: [
                for (final pick in _picks)
                  HomeWatchlistFilmCard(width: sizes.first.width, pick: pick),
              ]),
              scale: scale,
              light: light));
          await t.pumpAndSettle();
          final natural = [
            for (var i = 0; i < 3; i++)
              t.getSize(find.byType(HomeWatchlistFilmCard).at(i)).height
          ].reduce(math.max);
          expect(sizes.first.height, closeTo(natural, .1));
          expect(t.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('watch CTA and title keep separate film/showtimes actions',
      (t) async {
    final opened = <int>[], showtimes = <int>[];
    await t.pumpWidget(_frame(HomeWatchlistFilmRail(
        picks: _picks,
        onOpen: (pick) => opened.add(pick.movie.id),
        onShowtimes: (pick) => showtimes.add(pick.movie.id))));
    await t.pumpAndSettle();
    for (final pick in _picks) {
      final action = find.byKey(ValueKey('home-availability-${pick.movie.id}'));
      await t.ensureVisible(action);
      await t.tap(action);
      await t.ensureVisible(find.text(pick.movie.title));
      await t.tap(find.text(pick.movie.title));
    }
    expect(showtimes, [1368337]);
    expect(opened, [348, 348, 1368337, 634649, 634649]);
    expect(t.takeException(), isNull);
  });

  testWidgets('long service names wrap without pushing the CTA to the bottom',
      (t) async {
    const pick = HomeWatchlistPick(
        WatchlistMovieDetails(id: 348, title: 'Alien'),
        HomeWatchlistKind.included,
        provider: 'Amazon Prime Video with a selected subscription');
    await t.pumpWidget(_frame(
        HomeWatchlistFilmRail(
            picks: [pick, ..._picks.skip(1)],
            onOpen: (_) {},
            onShowtimes: (_) {}),
        scale: 2));
    await t.pumpAndSettle();
    final label = t.getRect(find.text(pick.availabilityTitle));
    final action =
        t.getRect(find.byKey(const ValueKey('home-availability-348')));
    expect(label.height, greaterThan(32));
    expect(action.top - label.bottom, closeTo(4, .1));
    final heights = [
      for (var i = 0; i < 3; i++)
        t.getSize(find.byType(HomeWatchlistFilmCard).at(i)).height
    ];
    expect(heights.toSet(), hasLength(1));
    expect(t.takeException(), isNull);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('loading cards are equal and have no active actions at $scale',
        (t) async {
      await t.pumpWidget(_frame(
          HomeWatchlistFilmRail(
              picks: const [],
              loading: true,
              onOpen: (_) => fail('Loading cannot open a film'),
              onShowtimes: (_) => fail('Loading cannot open showtimes')),
          scale: scale));
      await t.pumpAndSettle();
      final cards = find.byType(HomeWatchlistFilmCard);
      expect(cards, findsNWidgets(3));
      expect({for (var i = 0; i < 3; i++) t.getSize(cards.at(i)).height},
          hasLength(1));
      expect(
          t
              .widgetList<InkWell>(find.byType(InkWell))
              .every((w) => w.onTap == null),
          isTrue);
      expect(t.takeException(), isNull);
    });
  }
}
