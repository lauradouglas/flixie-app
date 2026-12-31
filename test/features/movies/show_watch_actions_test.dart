import 'dart:async';
import 'dart:convert';

import 'package:flixie_app/features/movies/presentation/widgets/show_episode_card.dart';
import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import 'show_detail_screen_test.dart'
    show TvDetailFixture, tvDetailApp, scrollTvControlIntoView;

final _mark = find.byKey(const ValueKey('show-mark-next'));

Future<void> verifyNextEpisode(WidgetTester tester) async {
  final fixture = TvDetailFixture()..install();
  addTearDown(fixture.dispose);
  await tester.pumpWidget(tvDetailApp(fixture));
  await tester.pumpAndSettle();
  await scrollTvControlIntoView(tester, _mark);
  expect(find.text('Season 1 · Episode 1'), findsOneWidget);
  expect(find.text('Pilot reveal'), findsNothing);
  expect(find.text('Rate show'), findsOneWidget);
  expect(tester.getCenter(_mark).dy,
      closeTo(tester.getCenter(find.text('Watchlist')).dy, 2));
  final gate = Completer<http.Response>();
  fixture.progressGate = gate;
  await tester.tap(_mark);
  await tester.pump();
  expect(find.text('Saving…'), findsOneWidget);
  await tester.tap(_mark);
  await tester.pump();
  expect(
      fixture.progressWrites.single.url.path, endsWith('/episodes/1/progress'));
  expect(jsonDecode(fixture.progressWrites.single.body)['watched'], true);
  gate.complete(http.Response('{}', 200));
  fixture.progressGate = null;
  await tester.pumpAndSettle();
  expect(find.text('Season 1 · Episode 2'), findsOneWidget);
  expect(find.text('Episode 2 reveal'), findsNothing);
  final progress = find.byKey(const ValueKey('show-episode-progress'));
  expect(tester.widget<LinearProgressIndicator>(progress).value, .5);
  await tester.tap(find.text('Undo'));
  await tester.pumpAndSettle();
  expect(fixture.watched[1], false);
  expect(find.text('Season 1 · Episode 1'), findsOneWidget);
  expect(tester.widget<LinearProgressIndicator>(progress).value, 0);
  expect(fixture.progressWrites, hasLength(2));
  expect(tester.takeException(), isNull);
}

void main() {
  testWidgets(
      'the primary button logs the displayed episode once and Undo restores it',
      verifyNextEpisode);

  testWidgets(
      'last released episode gives way to Rate show without logging a future episode',
      (tester) async {
    final f = TvDetailFixture()..install();
    addTearDown(f.dispose);
    f.watched[1] = true;
    await tester.pumpWidget(tvDetailApp(f));
    await tester.pumpAndSettle();
    expect(find.text('Mark E2 watched'), findsOneWidget);
    await tester.tap(_mark);
    await tester.pumpAndSettle();
    expect(f.progressWrites.single.url.path, endsWith('/episodes/2/progress'));
    expect(_mark, findsNothing);
    expect(find.text('All caught up'), findsOneWidget);
    expect(find.textContaining('Expected 2100-01-01'), findsOneWidget);
    expect(find.text('Episode 3 reveal'), findsNothing);
    final rate = find.widgetWithText(FilledButton, 'Rate show');
    await tester.tap(rate);
    await tester.pumpAndSettle();
    expect(find.text('Rate this show'), findsOneWidget);
    expect(f.progressWrites, hasLength(1));
    expect(f.watched[3], false);
  });

  testWidgets('Watchlist, show rating and episode navigation are independent',
      (tester) async {
    final f = TvDetailFixture()..install();
    addTearDown(f.dispose);
    await tester.pumpWidget(tvDetailApp(f));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Watchlist'));
    await tester.pumpAndSettle();
    expect(f.auth.account!.showWatchlist!.single['showId'], 101);
    expect(find.text('Saved'), findsOneWidget);
    await tester.tap(find.text('Rate show'));
    await tester.pumpAndSettle();
    expect(find.text('Your rating for the overall series'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('show-view-episodes')));
    await tester.pumpAndSettle();
    expect(find.byType(ShowEpisodeCard), findsNWidgets(3));
    expect(
        find.byTooltip('Episode progress guide').hitTestable(), findsOneWidget);
    expect(f.progressWrites, isEmpty);
  });

  testWidgets(
      'editing a personal show rating leaves the next episode untouched',
      (tester) async {
    final f = TvDetailFixture()
      ..userRating = 8
      ..install();
    addTearDown(f.dispose);
    await tester.pumpWidget(tvDetailApp(f));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Your 8/10'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('9'));
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Save rating');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Your 9/10'), findsOneWidget);
    expect(find.text('Season 1 · Episode 1'), findsOneWidget);
    expect(f.progressWrites, isEmpty);
  });

  testWidgets('Save for us saves the show once then opens its picker',
      (tester) async {
    final f = TvDetailFixture()..install();
    addTearDown(f.dispose);
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => SavedForUsController()..sync('viewer'),
      child: tvDetailApp(f),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save for us'));
    await tester.pumpAndSettle();
    expect(
        f.writes.where((r) => r.url.path.contains('watchlist')), hasLength(1));
    expect(find.text('Save this for us'), findsOneWidget);
    expect(find.text('Saved'), findsOneWidget);
    expect(f.progressWrites, isEmpty);
  });
}
