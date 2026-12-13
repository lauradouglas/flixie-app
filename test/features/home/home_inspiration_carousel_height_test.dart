import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/widgets/compact_trending_carousel.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_for_you_carousel.dart';
import 'package:flixie_app/models/movie_short.dart';

const _movies = [
  MovieShort(id: 348, name: 'Alien'),
  MovieShort(
      id: 935,
      name:
          'Dr. Strangelove or: How I Learned to Stop Worrying and Love the Bomb',
      releaseDate: '1964-01-29',
      voteAverage: 8.2,
      recommendationReasons: [
        'From your dark comedy favourites',
        'Because you enjoy character-led stories'
      ]),
  MovieShort(id: 578, name: 'Jaws'),
];

Widget _frame(bool trending, {double scale = 1}) => MaterialApp(
    theme: AppTheme.darkTheme,
    builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale), disableAnimations: true),
        child: child!),
    home: Scaffold(
        body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: trending
                ? CompactTrendingCarousel(
                    movies: _movies,
                    onDetails: (_) {},
                    onSave: (_) {},
                    onTrailer: (_) {})
                : HomeForYouCarousel(
                    movies: _movies,
                    onOpen: (_, __) {},
                    onSave: (_) {},
                    onSeen: (_, __) {},
                    onNotInterested: (_) {}))));

Finder _card(bool trending, int id) => trending
    ? find.byKey(ValueKey('compact-trending-card-$id'))
    : find.ancestor(
        of: find.byKey(ValueKey('home-pick-save-$id')),
        matching: find.byType(HomeForYouCard));

Future<void> _swipe(WidgetTester t, {bool back = false}) async {
  final pager = find.byType(PageView);
  await t.ensureVisible(pager);
  await t.pumpAndSettle();
  final view = Offset.zero & (t.view.physicalSize / t.view.devicePixelRatio);
  final visible = t.getRect(pager).intersect(view);
  expect(visible.height, greaterThan(44));
  await t.dragFrom(
      visible.center, Offset((back ? 1 : -1) * view.width * .8, 0));
  await t.pumpAndSettle();
}

void _controlsFollow(WidgetTester t, bool trending, int id, int page) {
  final card = t.getRect(_card(trending, id));
  final pager = t.getRect(find.byType(PageView));
  expect(pager.bottom, closeTo(card.bottom, .1),
      reason:
          'A taller hidden card must not leave space below the current card.');
  if (!trending) {
    final next = find.byTooltip('Next recommendation');
    expect(t.getRect(next).top - card.bottom, inInclusiveRange(0, 4));
    expect(t.getSize(next).height, greaterThanOrEqualTo(44));
  } else {
    final dot = find.byWidgetPredicate((w) =>
        w is Semantics && w.properties.label == 'Trending page $page of 3');
    expect(t.getRect(dot).top - card.bottom, inInclusiveRange(8, 16));
  }
}

void main() {
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
  });
  for (final trending in [false, true]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'controls follow short and tall ${trending ? 'Trending' : 'For you'} cards at $scale',
          (t) async {
        t.view.physicalSize = const Size(390, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await t.pumpWidget(_frame(trending, scale: scale));
        await t.pumpAndSettle();
        final shortHeight = t.getSize(_card(trending, 348)).height;
        _controlsFollow(t, trending, 348, 1);
        await _swipe(t);
        final tallHeight = t.getSize(_card(trending, 935)).height;
        expect(tallHeight, greaterThan(shortHeight));
        _controlsFollow(t, trending, 935, 2);
        await _swipe(t);
        _controlsFollow(t, trending, 578, 3);
        expect(t.getSize(_card(trending, 578)).height, lessThan(tallHeight));
        await _swipe(t, back: true);
        _controlsFollow(t, trending, 935, 2);
        expect(t.takeException(), isNull);
      });
    }
    testWidgets(
        'resizing ${trending ? 'Trending' : 'For you'} from last page follows only the visible pair',
        (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(_frame(trending));
      await t.pumpAndSettle();
      await _swipe(t);
      await _swipe(t);
      t.view.physicalSize = const Size(834, 1194);
      await t.pumpAndSettle();
      final pairHeight = math.max(t.getSize(_card(trending, 348)).height,
          t.getSize(_card(trending, 935)).height);
      expect(t.getSize(find.byType(PageView)).height, closeTo(pairHeight, .1));
      expect(t.widget<PageView>(find.byType(PageView)).controller!.page, 0);
      t.view.physicalSize = const Size(390, 844);
      await t.pumpAndSettle();
      _controlsFollow(t, trending, 348, 1);
      expect(t.takeException(), isNull);
    });
  }
}
