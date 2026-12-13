import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_diary_card.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

final now = DateTime(2026, 11, 13, 12);
const note = 'The detail in every scene makes this a lovely one to return to. '
    'The colour, timing and tiny background moments all add up. '
    'I noticed something different this time, and it made the ending feel more moving.';
MovieWatchEntry film(
        {String id = 'fictional-log',
        String? watched = '2026-11-12',
        double? rating = 8,
        String? notes = note,
        bool removed = false}) =>
    MovieWatchEntry(
        id: id,
        userId: 'fictional-casey',
        movieId: 120467,
        movie: const WatchlistMovieDetails(
            id: 120467, title: 'The Grand Budapest Hotel'),
        removed: removed,
        watchedAt: watched,
        rating: rating,
        notes: notes);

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

Future<void> reveal(WidgetTester t, Finder finder) async {
  await t.ensureVisible(finder);
  await t.pumpAndSettle();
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
    const Size(834, 1194)
  ]) {
    for (final scale in [1.0, 2.0]) {
      for (final light in [false, true]) {
        testWidgets('recent diary opens and expands at $size/$scale/$light',
            (t) async {
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          var opens = 0;
          await t.pumpWidget(frame(
              HomeDiaryCard(
                  entry: film(), clock: () => now, onOpen: () => opens++),
              scale: scale,
              light: light));
          await t.pumpAndSettle();
          expect(find.text('Your film diary'), findsOneWidget);
          expect(find.text('Your recent watch'), findsOneWidget);
          expect(find.text('8/10'), findsOneWidget);
          expect(find.text(note), findsNothing);
          final full = find.text('Read your full note');
          await reveal(t, full);
          await t.tap(full);
          await t.pumpAndSettle();
          expect(find.text(note), findsOneWidget);
          final less = find.text('Show less');
          await reveal(t, less);
          await t.tap(less);
          await t.pumpAndSettle();
          expect(find.text(note), findsNothing);
          final open = find.byKey(const ValueKey('home-diary-open'));
          await reveal(t, open);
          expect(t.getSize(open).height, greaterThanOrEqualTo(44));
          await t.tap(open);
          expect(opens, 1);
          expect(t.widget<AspectRatio>(find.byType(AspectRatio)).aspectRatio,
              2 / 3);
          expect(t.takeException(), isNull);
        });
      }
    }
  }
  for (final watched in ['2026-04-03', null, '2026-11-14']) {
    testWidgets('old, undated and future history is a diary shortcut: $watched',
        (t) async {
      var opens = 0;
      await t.pumpWidget(frame(
          HomeDiaryCard(
              entry: film(watched: watched),
              clock: () => now,
              onOpen: () => opens++),
          scale: 2));
      await t.pumpAndSettle();
      expect(find.text('Your film diary'), findsOneWidget);
      expect(find.text('The Grand Budapest Hotel'), findsNothing);
      expect(find.text(note), findsNothing);
      expect(find.text('8/10'), findsNothing);
      final open = find.byKey(const ValueKey('home-diary-open'));
      await reveal(t, open);
      await t.tap(open);
      expect(opens, 1);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('a new entry resets the expanded private note', (t) async {
    await t.pumpWidget(
        frame(HomeDiaryCard(entry: film(), clock: () => now, onOpen: () {})));
    await reveal(t, find.text('Read your full note'));
    await t.tap(find.text('Read your full note'));
    await t.pumpAndSettle();
    expect(find.text(note), findsOneWidget);
    await t.pumpWidget(frame(HomeDiaryCard(
        entry: film(id: 'another-log'), clock: () => now, onOpen: () {})));
    await t.pumpAndSettle();
    expect(find.text(note), findsNothing);
    expect(find.text('Read your full note'), findsOneWidget);
  });
  testWidgets('a preview ages into a shortcut when the app resumes', (t) async {
    var current = now;
    await t.pumpWidget(frame(
        HomeDiaryCard(entry: film(), clock: () => current, onOpen: () {})));
    await t.pumpAndSettle();
    expect(find.text('Your recent watch'), findsOneWidget);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    current = DateTime(2026, 11, 26, 12);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(find.text('Your recent watch'), findsNothing);
    expect(find.text('Your films, ratings and notes'), findsOneWidget);
    expect(find.text(note), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets(
      'missing rating and note do not invent placeholders; zero is real',
      (t) async {
    await t.pumpWidget(frame(HomeDiaryCard(
        entry: film(rating: null, notes: ' '),
        clock: () => now,
        onOpen: () {})));
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.star_rounded), findsNothing);
    expect(find.text('Read your full note'), findsNothing);
    await t.pumpWidget(frame(HomeDiaryCard(
        entry: film(rating: 0, notes: null), clock: () => now, onOpen: () {})));
    await t.pumpAndSettle();
    expect(find.text('0/10'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('empty preview offers the diary; deleted entries never show',
      (t) async {
    var opens = 0;
    await t
        .pumpWidget(frame(HomeDiaryCard(entry: null, onOpen: () => opens++)));
    await t.pumpAndSettle();
    await t.tap(find.text('Open diary'));
    expect(opens, 1);
    expect(find.byType(AspectRatio), findsNothing);
    await t.pumpWidget(
        frame(HomeDiaryCard(entry: film(removed: true), onOpen: () {})));
    await t.pumpAndSettle();
    expect(find.text('Your film diary'), findsNothing);
  });
}
