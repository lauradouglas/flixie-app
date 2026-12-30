import 'dart:convert';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/features/movies/models/episode_catch_up.dart';
import 'package:flixie_app/features/movies/presentation/widgets/episode_catch_up_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_episode_card.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_episodes_section.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../support/api_fixture.dart' show pumpUntilDecoded;
import 'show_detail_screen_test.dart'
    show TvDetailFixture, tvDetailApp, openTvEpisodes, scrollTvControlIntoView;

Map<String, dynamic> _series(
    {List<int> lengths = const [3, 3],
    Set<int> watched = const {102},
    Map<int, String?> dates = const {}}) {
  return {
    'id': 101,
    'name': 'Grey’s Anatomy',
    'episodeProgressCapabilities': {'catchUp': true},
    'numberOfSeasons': lengths.length,
    'seasons': [
      for (var s = 1; s <= lengths.length; s++)
        {
          'id': s,
          'seasonNumber': s,
          'episodeCount': lengths[s - 1],
          'episodes': [
            for (var i = 1; i <= lengths[s - 1]; i++)
              {
                'id': s * 100 + i,
                'seasonNumber': s,
                'episodeNumber': i,
                'name': 'Spoiler $s.$i',
                'airDate': dates.containsKey(s * 100 + i)
                    ? dates[s * 100 + i]
                    : '2020-01-01',
                if (watched.contains(s * 100 + i))
                  'userState': {
                    'watched': true,
                    'watchedAt': '2024-01-01',
                    'rating': 9
                  }
              }
          ]
        }
    ]
  };
}

const _revision = '2026-01-01T10:30:00.000Z';
Future<TvDetailFixture> _open(WidgetTester tester,
    {Map<String, dynamic>? details}) async {
  final fixture = TvDetailFixture()
    ..showDetails = details ?? _series()
    ..onCatchUp = (request) => http.Response(
        jsonEncode({
          'episodeIds': jsonDecode(request.body)['episodeIds'],
          'revision': _revision
        }),
        200);
  fixture.install();
  addTearDown(fixture.dispose);
  await tester.pumpWidget(tvDetailApp(fixture));
  if (details != null) {
    await pumpUntilDecoded(tester, find.text(details['name'] as String));
  }
  await tester.pumpAndSettle();
  await openTvEpisodes(tester);
  return fixture;
}

Future<void> _openPicker(WidgetTester tester) async {
  final row = find.byKey(const ValueKey('show-episode-catch-up'));
  await scrollTvControlIntoView(tester, row);
  await tester.tap(row);
  await tester.pumpAndSettle();
  expect(find.text('Choose an episode'), findsOneWidget);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

// The show rating lookup uses POST even when opening a read-only screen.
Iterable<http.Request> _writes(TvDetailFixture fixture) => fixture.writes
    .where((request) => !request.url.path.endsWith('/user/rating'));

Future<void> verifyEpisodeCatchUp(WidgetTester tester) async {
  final fixture = await _open(tester);
  await _openPicker(tester);
  await _tap(tester, find.byKey(const ValueKey('catch-up-season')));
  await tester.tap(find.text('2').hitTestable().last);
  await tester.pumpAndSettle();
  await _tap(tester, find.byKey(const ValueKey('catch-up-episode-201')));
  expect(find.text('Season 1 and episode 1 of season 2'), findsOneWidget);
  expect(find.text('Up next · S2 E2'), findsOneWidget);
  expect(find.textContaining('One episode is already marked.'), findsOneWidget);
  expect(_writes(fixture), isEmpty);
  final before = fixture.auth.revisionFor(ActivityArea.showProgress);
  final plans = fixture.auth.revisionFor(ActivityArea.plans);
  await _tap(tester, find.text('Mark 3 episodes watched'));
  expect(fixture.auth.revisionFor(ActivityArea.showProgress), before + 1);
  expect(fixture.auth.revisionFor(ActivityArea.plans), plans);
  final post = _writes(fixture).single;
  expect(post.method, 'POST');
  expect(post.url.path, '/users/viewer/shows/101/episode-catch-up');
  expect(jsonDecode(post.body), {
    'action': 'mark',
    'episodeIds': [101, 103, 201],
    'episodeId': 201,
    'seasonNumber': 2,
    'episodeNumber': 1
  });
  expect(find.text('Spoiler 2.1'), findsOneWidget);
  expect(find.text('Spoiler 2.2'), findsNothing);
  await tester.tap(find.text('Undo').hitTestable());
  await tester.pumpAndSettle();
  expect(_writes(fixture).length, 2);
  expect(fixture.auth.revisionFor(ActivityArea.showProgress), before + 2);
  expect(jsonDecode(_writes(fixture).last.body), {
    'action': 'undo',
    'episodeIds': [101, 103, 201],
    'revision': _revision
  });
  expect(find.text('Spoiler 2.1'), findsNothing);
  expect(find.text('0 of 3 watched'), findsWidgets);
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox());
}

Future<void> verifySeasonRecovery(WidgetTester tester) async {
  final series = _series(lengths: List.filled(23, 3), watched: {});
  final rows = series['seasons'] as List;
  final requests = <int>[];
  final failOnce = {2, 3};
  final fixture = TvDetailFixture()
    ..showDetails = {
      ...series,
      'seasons': [
        for (var i = 1; i <= 23; i++)
          {
            'id': i,
            'seasonNumber': i,
            'episodeCount': 3,
            'catalogueEpisodeCount': 3,
            'episodesPending': true,
            'watchedEpisodeCount': i == 1 ? 1 : 0,
            if (i == 1)
              'progress': [
                {
                  'episodeId': 102,
                  'episodeNumber': 2,
                  'watched': true,
                  'rating': 8
                }
              ]
          }
      ]
    }
    ..onSeason = (n) {
      requests.add(n);
      if (failOnce.remove(n)) {
        return http.Response('{"message":"Unavailable"}', 503);
      }
      return http.Response(
          jsonEncode({
            ...rows[n - 1] as Map,
            'showId': 101,
            'catalogueEpisodeCount': 3,
          }),
          200);
    }
    ..onCatchUp = (request) => http.Response(
        jsonEncode({
          'episodeIds': jsonDecode(request.body)['episodeIds'],
          'revision': _revision
        }),
        200);
  fixture.install();
  addTearDown(fixture.dispose);
  await tester.pumpWidget(tvDetailApp(fixture));
  await tester.pumpAndSettle();
  await openTvEpisodes(tester);
  expect(requests, [1]);
  expect(
      fixture.reads
          .where((r) => r.url.queryParameters['seasonIndex'] == 'true'),
      hasLength(1));
  expect(find.text('Spoiler 1.2'), findsOneWidget);
  Finder chip(int n) => find.widgetWithText(FlixiePill, 'Season $n');
  await _tap(tester, chip(2));
  expect(find.text('Season 2 couldn’t load.'), findsOneWidget);
  await _tap(tester, chip(1));
  expect(find.text('Spoiler 1.2'), findsOneWidget);
  expect(requests, [1, 2]);
  failOnce.add(2);
  await _tap(tester, chip(2));
  await _tap(tester, find.byKey(const ValueKey('retry-show-season')));
  expect(requests, [1, 2, 2, 2]);
  expect(find.byType(ShowEpisodeCard), findsNWidgets(3));
  await _openPicker(tester);
  await _tap(tester, find.byKey(const ValueKey('catch-up-season')));
  await tester.tap(find.text('4').hitTestable().last);
  await tester.pumpAndSettle();
  expect(find.text('Retry missing seasons'), findsOneWidget);
  expect(find.byKey(const ValueKey('confirm-episode-catch-up')), findsNothing);
  expect(_writes(fixture), isEmpty);
  await _tap(tester, find.text('Retry missing seasons'));
  expect(requests, [1, 2, 2, 2, 4, 3, 3]);
  await _tap(tester, find.byKey(const ValueKey('catch-up-episode-401')));
  await _tap(tester, find.text('Mark 9 episodes watched'));
  expect(jsonDecode(_writes(fixture).single.body)['episodeIds'],
      [101, 103, 201, 202, 203, 301, 302, 303, 401]);
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox());
}

const _seasonLengths = [
  9,
  27,
  25,
  17,
  24,
  24,
  22,
  24,
  24,
  24,
  25,
  24,
  24,
  24,
  25,
  21,
  17,
  20,
  20,
  10,
  18,
  18
];

void main() {
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });
  test(
      'season 22 includes earlier seasons and skips existing watches and specials',
      () {
    final json = _series(lengths: _seasonLengths, watched: {2202, 2206});
    (json['seasons'] as List).insert(0, {'seasonNumber': 0, 'episodeCount': 1});
    final range = EpisodeCatchUp(TvShow.fromJson(json)).through(2205)!;
    expect(range.description, 'Seasons 1–21 and episodes 1–5 of season 22');
    expect(range.changes.length, 452);
    expect(range.changes.first.id, 101);
    expect(range.changes.last.id, 2205);
    expect(range.changes.any((e) => e.id == 2202), false);
    expect(range.next!.id, 2207);
  });
  test('no range extends past a gap, missing date or unaired episode', () {
    for (final date in [null, '2025-02-31', '2999-01-01']) {
      final catalogue =
          EpisodeCatchUp(TvShow.fromJson(_series(dates: {103: date})));
      expect(catalogue.through(102)!.changes.single.id, 101);
      expect(catalogue.through(102)!.next, isNull);
      expect(catalogue.through(201), isNull);
    }
    final gap = _series();
    (gap['seasons'] as List).first['episodeCount'] = 4;
    expect(EpisodeCatchUp(TvShow.fromJson(gap)).bySeason, isEmpty);
  });
  test('combined episodes keep their catalogue numbers through S22 E5', () {
    final data = _series(lengths: const [
      9,
      27,
      25,
      16,
      24,
      23,
      22,
      24,
      24,
      24,
      24,
      24,
      24,
      24,
      25,
      21,
      17,
      20,
      20,
      10,
      18,
      18
    ], watched: {});
    final seasons = data['seasons'] as List;
    for (final pair in {3: 23, 6: 2, 8: 2}.entries) {
      final season = seasons[pair.key - 1];
      final episodes = season['episodes'] as List;
      episodes.removeAt(pair.value - 1);
      season['episodeCount'] = episodes.length;
      season['catalogueEpisodeCount'] = episodes.length;
    }
    final range = EpisodeCatchUp(TvShow.fromJson(data)).through(2205)!;
    expect(range.changes.length, 447);
    expect(range.next!.id, 2206);
    expect(range.changes.map((e) => e.id),
        containsAllInOrder([322, 324, 601, 603, 801, 803, 2205]));
    expect(range.changes.map((e) => e.id),
        isNot(anyElement(isIn([323, 602, 802]))));
    seasons[2]['catalogueEpisodeCount'] = 25;
    expect(EpisodeCatchUp(TvShow.fromJson(data)).through(2205), isNull);
    seasons[2].remove('catalogueEpisodeCount');
    expect(EpisodeCatchUp(TvShow.fromJson(data)).through(2205), isNull);
  });
  testWidgets('retry restores the episode picker after a partial show response',
      (tester) async {
    final fixture = TvDetailFixture()
      ..showDetails = {
        'id': 101,
        'name': 'Grey’s Anatomy',
        'numberOfSeasons': 23,
        'seasons': [],
        'episodeMetadataUnavailable': true,
      };
    fixture.install();
    addTearDown(fixture.dispose);
    int reads({bool summary = false}) => fixture.reads
        .where((r) =>
            r.url.path == '/shows/id/101' &&
            (r.url.queryParameters['summary'] == 'true') == summary)
        .length;
    await tester.pumpWidget(tvDetailApp(fixture));
    await tester.pump();
    expect(reads(), 1);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await openTvEpisodes(tester);
    expect(reads(), 2);
    expect(find.text('Episode details unavailable'), findsNothing);
    final retry = find.descendant(
        of: find.byType(ShowEpisodesSection), matching: find.text('Retry'));
    expect(retry, findsOneWidget);
    fixture.showDetails = _series();
    await _tap(tester, retry);
    expect(reads(), 3);
    expect(reads(summary: true), 1);
    await _openPicker(tester);
    expect(_writes(fixture), isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('retry only the missing season and keep prior progress',
      verifySeasonRecovery);
  testWidgets('catch up across seasons with one write and one Undo',
      verifyEpisodeCatchUp);
  testWidgets('jump from season 1 to S22 E5 and reveal the selected season',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final fixture = await _open(tester,
        details: _series(lengths: _seasonLengths, watched: {}));
    await _openPicker(tester);
    await _tap(tester, find.byKey(const ValueKey('catch-up-season')));
    for (var i = 0;
        i < 8 && find.text('22').hitTestable().evaluate().isEmpty;
        i++) {
      await tester.drag(
          find.byType(ListView).hitTestable().last, const Offset(0, -220));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('22').hitTestable());
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const ValueKey('catch-up-episode-2205')));
    expect(find.text('Up next · S22 E6'), findsOneWidget);
    expect(
        find.text('Mark 453 episodes watched').hitTestable(), findsOneWidget);
    await _tap(tester, find.text('Mark 453 episodes watched'));
    expect(jsonDecode(_writes(fixture).single.body)['episodeId'], 2205);
    expect(find.text('Season 22').hitTestable(), findsWidgets);
    expect(find.text('5 of 18 watched'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
      'a watched episode opens a preselected preview and closing it writes nothing',
      (tester) async {
    final fixture = await _open(tester);
    await scrollTvControlIntoView(tester, find.text('Spoiler 1.2'));
    await tester.tap(find.text('Spoiler 1.2'));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Mark watched up to here'));
    expect(find.text('Season 1, episodes 1–2'), findsOneWidget);
    expect(find.text('Mark 1 episode watched'), findsOneWidget);
    await _tap(tester, find.byTooltip('Close'));
    expect(find.byType(EpisodeCatchUpSheet), findsNothing);
    expect(_writes(fixture), isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('single checkbox still saves immediately and offers inline Undo',
      (tester) async {
    final fixture = await _open(tester);
    final tick = find.descendant(
        of: find.byType(ShowEpisodeCard).last, matching: find.byType(Checkbox));
    await scrollTvControlIntoView(tester, tick);
    await tester.tap(tick);
    await tester.pumpAndSettle();
    expect(fixture.progressWrites.single.url.path, endsWith('/103/progress'));
    expect(fixture.watched[103], true);
    expect(find.byType(EpisodeCatchUpSheet), findsNothing);
    await _tap(tester, find.widgetWithText(TextButton, 'Undo'));
    expect(fixture.watched[103], false);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
      'stale progress refreshes without optimistically revealing spoilers',
      (tester) async {
    final fixture = await _open(tester);
    fixture.onCatchUp = (_) => http.Response('{"message":"Changed"}', 409);
    await _openPicker(tester);
    await _tap(tester, find.byKey(const ValueKey('catch-up-episode-103')));
    final before = fixture.reads.length;
    await _tap(tester, find.text('Mark 2 episodes watched'));
    expect(find.text('Progress changed. Review the episodes again.'),
        findsOneWidget);
    expect(fixture.reads.length, greaterThan(before));
    expect(find.text('Spoiler 1.3'), findsNothing);
    expect(find.text('Spoiler 1.2'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('changing accounts removes an open preview', (tester) async {
    final fixture = await _open(tester);
    await _openPicker(tester);
    fixture.auth.select('someone-else');
    await tester.pumpAndSettle();
    expect(find.byType(EpisodeCatchUpSheet), findsNothing);
    expect(_writes(fixture), isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(1024, 1366)
  ]) {
    testWidgets('picker scrolls at large text on $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      EpisodeRange? selection;
      await tester.pumpWidget(MaterialApp(
          theme: size.width == 320 ? AppTheme.lightTheme : AppTheme.darkTheme,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!),
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () async {
                        selection = await showFlixiePromptSheet<EpisodeRange>(
                            context: context,
                            maxHeightFraction: .87,
                            maxWidth: 540,
                            builder: (_) => EpisodeCatchUpSheet(
                                catalogue: EpisodeCatchUp(
                                    TvShow.fromJson(_series(lengths: [24]))),
                                initialSeason: 1));
                      },
                      child: const Text('Open'))))));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const ValueKey('catch-up-episode-124')));
      await _tap(tester, find.text('Mark 23 episodes watched'));
      expect(selection?.end.id, 124);
      expect(tester.takeException(), isNull);
    });
  }
}
