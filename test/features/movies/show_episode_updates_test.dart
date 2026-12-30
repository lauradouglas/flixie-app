import 'dart:async';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_detail_images.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_episode_card.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_episodes_section.dart';
import 'package:flixie_app/features/settings/data/episode_spoiler_preference.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'show_detail_screen_test.dart'
    show TvDetailFixture, tvDetailApp, openTvEpisodes, scrollTvControlIntoView;

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await EpisodeSpoilerPreference.instance.setHidden(false);
  });

  Future<TvDetailFixture> open(WidgetTester tester, {double scale = 1}) async {
    final fixture = TvDetailFixture()..install(hideSpoilers: false);
    addTearDown(fixture.dispose);
    await tester.pumpWidget(tvDetailApp(fixture, scale: scale));
    await tester.pumpAndSettle();
    await openTvEpisodes(tester);
    return fixture;
  }

  Future<void> toggleSpoilers(WidgetTester tester) async {
    await tester.tap(find.text('Hide spoilers'));
    // The singleton was loaded in setUp's real async zone. Let its cached
    // future and preference write finish before asserting or starting a test.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(EpisodeSpoilerPreference.instance.saving, isFalse);
  }

  testWidgets('unwatched episode details are visible before opening or saving',
      (tester) async {
    final fixture = await open(tester);
    final first = find.byType(ShowEpisodeCard).first;
    await scrollTvControlIntoView(tester, first);
    expect(find.descendant(of: first, matching: find.text('Pilot reveal')),
        findsOneWidget);
    expect(find.text('Secret story 1'), findsOneWidget);
    expect(find.descendant(of: first, matching: find.byType(EpisodeStill)),
        findsOneWidget);
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse);
    expect(fixture.watched.values.every((watched) => !watched), isTrue);
    expect(fixture.progressWrites, isEmpty);
    final synopsis = tester.widget<Text>(find.text('Secret story 1'));
    expect(synopsis.style!.fontSize, 14);
    expect(synopsis.maxLines, isNull);
    expect(synopsis.overflow, isNull);
    final cards = find.byType(ShowEpisodeCard);
    expect(find.descendant(of: cards.last, matching: find.byType(Divider)),
        findsNothing);
    await tester
        .tap(find.descendant(of: first, matching: find.byType(InkWell)).first);
    await tester.pumpAndSettle();
    final sheet = find.byType(DraggableScrollableSheet);
    expect(find.descendant(of: sheet, matching: find.text('Pilot reveal')),
        findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('Secret story 1')),
        findsOneWidget);
    expect(fixture.progressWrites, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'mark watched retains the section, checkbox, artwork, season and scroll position',
      (tester) async {
    final fixture = await open(tester);
    final first = find.byType(ShowEpisodeCard).first;
    final checkbox =
        find.descendant(of: first, matching: find.byType(Checkbox));
    await scrollTvControlIntoView(tester, checkbox);
    final sectionElement = tester.element(find.byType(ShowEpisodesSection));
    final cardElement = tester.element(first);
    final checkboxElement = tester.element(checkbox);
    final stillElement = tester.element(
        find.descendant(of: first, matching: find.byType(EpisodeStill)));
    final position = Scrollable.of(cardElement).position;
    final offset = position.pixels;
    final selection = tester
        .widget<ShowEpisodesSection>(find.byType(ShowEpisodesSection))
        .selectedSeason;
    final reads = fixture.reads.length;
    final actionRect = tester.getRect(checkbox);
    fixture.progressGate = Completer<http.Response>();
    await tester.tap(checkbox);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(fixture.progressWrites.length, 1);
    expect(fixture.watched[1], isFalse);
    expect(
        tester.element(find.byType(ShowEpisodesSection)), same(sectionElement));
    expect(tester.element(first), same(cardElement));
    expect(tester.element(checkbox), same(checkboxElement));
    expect(tester.getRect(checkbox), actionRect);
    expect(tester.widget<Checkbox>(checkbox).onChanged, isNull);
    expect(find.text('Secret story 1'), findsOneWidget);
    expect(position.pixels, closeTo(offset, 0.01));
    fixture.progressGate!.complete(http.Response('{}', 200));
    await tester.pumpAndSettle();
    expect(fixture.watched[1], isTrue);
    expect(tester.widget<Checkbox>(checkbox).value, isTrue);
    expect(tester.element(first), same(cardElement));
    expect(tester.element(checkbox), same(checkboxElement));
    expect(
        tester.element(
            find.descendant(of: first, matching: find.byType(EpisodeStill))),
        same(stillElement));
    expect(position.pixels, closeTo(offset, 0.01));
    expect(
        tester
            .widget<ShowEpisodesSection>(find.byType(ShowEpisodesSection))
            .selectedSeason,
        selection);
    expect(find.text('1 of 3 watched'), findsOneWidget);
    expect(fixture.reads.length, reads,
        reason: 'saving must not reload the catalogue or show');
    fixture.progressGate = null;
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    expect(fixture.watched[1], isFalse);
    expect(find.text('0 of 3 watched'), findsOneWidget);
    expect(find.text('Secret story 1'), findsOneWidget);
    expect(position.pixels, closeTo(offset, 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'leaving before the episode saves still refreshes Continue Watching',
      (tester) async {
    final fixture = await open(tester);
    final checkbox = find.descendant(
        of: find.byType(ShowEpisodeCard).first,
        matching: find.byType(Checkbox));
    await scrollTvControlIntoView(tester, checkbox);
    fixture.progressGate = Completer<http.Response>();
    final before = fixture.auth.revisionFor(ActivityArea.showProgress);
    await tester.tap(checkbox);
    await tester.pump();
    expect(fixture.progressWrites, hasLength(1));
    await tester.pumpWidget(const SizedBox());
    expect(fixture.auth.revisionFor(ActivityArea.showProgress), before);
    fixture.progressGate!.complete(http.Response('{}', 200));
    await tester.pumpAndSettle();
    expect(fixture.watched[1], isTrue);
    expect(fixture.auth.revisionFor(ActivityArea.showProgress), before + 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'failed episode save retains visible details and progress for retry',
      (tester) async {
    final fixture = await open(tester);
    final first = find.byType(ShowEpisodeCard).first;
    final checkbox =
        find.descendant(of: first, matching: find.byType(Checkbox));
    await scrollTvControlIntoView(tester, checkbox);
    final element = tester.element(first);
    final reads = fixture.reads.length;
    fixture.failProgress = true;
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    expect(fixture.watched[1], isFalse);
    expect(tester.widget<Checkbox>(checkbox).value, isFalse);
    expect(tester.widget<Checkbox>(checkbox).onChanged, isNotNull);
    expect(tester.element(first), same(element));
    expect(find.text('Secret story 1'), findsOneWidget);
    expect(find.text('Unable to update episode progress'), findsOneWidget);
    fixture.failProgress = false;
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    expect(fixture.watched[1], isTrue);
    expect(fixture.reads.length, reads);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Hide spoilers hides unwatched titles, images and synopses and is reversible',
      (tester) async {
    await open(tester);
    await scrollTvControlIntoView(tester, find.byType(SwitchListTile));
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse);
    await toggleSpoilers(tester);
    expect(EpisodeSpoilerPreference.instance.hide, isTrue);
    expect(find.text('Pilot reveal'), findsNothing);
    expect(find.text('Secret story 1'), findsNothing);
    expect(find.byType(EpisodeStill), findsNothing);
    await toggleSpoilers(tester);
    expect(EpisodeSpoilerPreference.instance.hide, isFalse);
    expect(find.descendant(of: find.byType(ShowEpisodeCard).first,
        matching: find.text('Pilot reveal')), findsOneWidget);
    expect(find.text('Secret story 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(320, 800),
    const Size(430, 932),
    const Size(844, 390),
    const Size(1024, 1366)
  ]) {
    testWidgets('visible episode details reflow at $size and doubled text',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fixture = await open(tester, scale: 2);
      await scrollTvControlIntoView(tester, find.byType(ShowEpisodeCard).first);
      expect(find.text('Secret story 1'), findsOneWidget);
      expect(fixture.progressWrites, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }
}
