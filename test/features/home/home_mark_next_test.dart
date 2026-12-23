import 'dart:async';
import 'dart:convert';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/home/presentation/controllers/home_continue_watching_controller.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_continue_watching_cue.dart';
import 'package:flixie_app/features/movies/data/season_rating_reminder_store.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/film_guidance_fixture.dart';
import 'continue_watching_summary_test.dart' show quickShow;

void main() {
  const owner = 'fictional-casey';
  const revision = '2026-11-12T12:00:00.000Z';
  const selection = [
    {'id': 3, 'season': 1, 'number': 3, 'previous': null}
  ];
  const completion = {
    'seasonNumber': 1,
    'episodeIds': [1, 2, 3],
    'lastAirDate': '2020-01-01',
    'posterPath': '/season.jpg'
  };
  const receipt = {
    'episodeIds': [3],
    'revision': revision,
    'completedSeason': completion
  };
  final json = quickShow.toJson();
  json['quickProgress']['capabilities']['markNext'] = true;
  json['quickProgress']['seasonTotalEpisodes'] = 3;
  final show = ContinueWatchingShow.fromJson(json);
  final reminders = SeasonRatingReminderStore.shared;
  final requests = <http.Request>[];
  late Future<http.Response> Function() respond;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiClient.setToken('fictional-local-test-token');
    requests.clear();
    ApiClient.useClientForTesting(MockClient((request) async {
      requests.add(request);
      return respond();
    }));
  });
  tearDown(() {
    ApiClient.useClientForTesting(null);
    ApiClient.setToken(null);
  });

  testWidgets(
      'tapping Watched saves once, offers the season rating and undoes by revision',
      (t) async {
    final auth = GuidanceAuth();
    addTearDown(auth.dispose);
    respond = () async => http.Response(jsonEncode(receipt), 200);
    await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
                body: HomeContinueWatchingCue(show: show, onOpen: () {})))));
    await t.pumpAndSettle();
    expect(requests, isEmpty);
    await t.tap(find.text('Watched S1 E3'));
    await t.pumpAndSettle();
    final request = requests.single;
    expect(request.method, 'PATCH');
    expect(request.url.path, '/users/$owner/shows/15621/episodes/progress');
    expect(jsonDecode(request.body),
        {'action': 'markNext', 'episodes': selection, 'watchedAt': null});
    expect(find.text('Episode logged'), findsOneWidget);
    final pending = await reminders.pending(owner);
    expect(pending?.episodeIds, [1, 2, 3]);
    expect(pending?.posterPath, '/season.jpg');
    respond = () async => http.Response('{"episodeIds":[3]}', 200);
    await t.tap(find.text('Undo'));
    await t.pumpAndSettle();
    expect(requests, hasLength(2));
    expect(jsonDecode(requests.last.body), {
      'action': 'undo',
      'revision': revision,
      'restoreWatched': false,
      'episodes': selection,
    });
    expect(await reminders.pending(owner), isNull);
    expect(find.text('Episode progress restored'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });

  for (final status in [409, 503, 200]) {
    test('conflict, outage or wrong receipt ($status) never replay the write',
        () async {
      final controller =
          HomeContinueWatchingController(currentUserId: () => owner);
      addTearDown(controller.dispose);
      controller.sync(owner, show.showId, 0, summary: show);
      respond = () async => http.Response(
          jsonEncode({
            ...receipt,
            'episodeIds': [4]
          }),
          status);
      expect(await controller.save(3), isNull);
      expect(controller.error, isNotNull);
      expect(requests.single.method, 'PATCH');
      expect(await reminders.pending(owner), isNull);
    });
  }

  test(
      'cached, duplicate and stale selections cannot mark another episode or account',
      () async {
    var current = owner;
    final controller =
        HomeContinueWatchingController(currentUserId: () => current);
    addTearDown(controller.dispose);
    controller.sync(owner, show.showId, 0, summary: show.asCached());
    expect(await controller.save(3), isNull);
    controller.sync(owner, show.showId, 0, summary: show);
    expect(await controller.save(4), isNull);
    expect(requests, isEmpty);
    final gate = Completer<http.Response>();
    respond = () => gate.future;
    final first = controller.save(3);
    expect(await controller.save(3), isNull);
    await Future<void>.delayed(Duration.zero);
    current = 'fictional-robin';
    controller.sync(current, show.showId, 0, summary: show);
    gate.complete(http.Response(jsonEncode(receipt), 200));
    expect(await first, isNull);
    expect(requests, hasLength(1));
    expect(await reminders.pending(owner), isNull);
    expect(await reminders.pending(current), isNull);
  });

  test('a normal watch in season two preserves the prior season invitation',
      () async {
    final controller =
        HomeContinueWatchingController(currentUserId: () => owner);
    addTearDown(controller.dispose);
    controller.sync(owner, show.showId, 0, summary: show);
    respond = () async => http.Response(jsonEncode(receipt), 200);
    expect((await controller.save(3))?.saved, 1);
    final next = show.toJson();
    next['quickProgress']['nextEpisode'] = {
      'id': 4,
      'seasonNumber': 2,
      'episodeNumber': 1,
      'airDate': '2021-01-01'
    };
    next['quickProgress']['seasonWatchedEpisodes'] = 0;
    controller.sync(owner, show.showId, 1,
        summary: ContinueWatchingShow.fromJson(next));
    respond = () async => http.Response(
        jsonEncode({
          'episodeIds': [4],
          'revision': revision
        }),
        200);
    expect((await controller.save(4))?.saved, 1);
    expect(requests, hasLength(2));
    expect((await reminders.pending(owner))?.seasonNumber, 1);
  });

  test('optional invalid season metadata preserves the exact save and Undo',
      () async {
    final controller =
        HomeContinueWatchingController(currentUserId: () => owner);
    addTearDown(controller.dispose);
    controller.sync(owner, show.showId, 0, summary: show);
    respond = () async => http.Response(
        jsonEncode({
          ...receipt,
          'completedSeason': {
            ...completion,
            'episodeIds': [1, 3, 3]
          }
        }),
        200);
    final result = await controller.save(3);
    expect(result?.undo.revisions, {3: revision});
    expect(await reminders.pending(owner), isNull);
    expect(controller.supportsQuickActions, false);
    expect(requests, hasLength(1));
  });
}
