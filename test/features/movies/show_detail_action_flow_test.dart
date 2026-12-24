import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/features/movies/presentation/controllers/show_detail_controller.dart';
import 'package:flixie_app/features/movies/presentation/show_detail_action_flow.dart';
import 'show_detail_controller_test.dart';
import 'movie_detail_action_flow_test.dart' show ActionAnalytics;

class EpisodeAnalytics extends ActionAnalytics {
  final watched = <int>[];
  @override
  Future<void> episodeWatched(
      {required int showId,
      required int episodeId,
      required int seasonNumber}) async {
    watched.add(episodeId);
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  late ShowAuth auth;
  late ShowData service;
  late ShowDetailController data;
  late ShowDetailActionFlow flow;
  late EpisodeAnalytics analytics;
  final requests = <http.Request>[];
  Completer<http.Response>? gate;
  bool failSecond = false;
  setUp(() async {
    GuestAccess.clear();
    requests.clear();
    gate = null;
    failSecond = false;
    analytics = EpisodeAnalytics();
    auth = ShowAuth();
    service = ShowData();
    data = ShowDetailController(auth: auth, service: service);
    final client = MockClient((request) async {
      requests.add(request);
      if (gate != null) return gate!.future;
      if (failSecond && request.url.path.contains('/episodes/2/')) {
        return http.Response('{"message":"offline"}', 503);
      }
      return http.Response(
          jsonEncode({'voteAverage': 8.5, 'voteCount': 4}), 200);
    });
    ApiClient.useClientForTesting(client);
    final loading = data.load('1');
    service.ready(1, 'viewer');
    await loading;
    addTearDown(() {
      ApiClient.useClientForTesting(null);
      client.close();
      data.dispose();
      auth.dispose();
    });
  });
  tearDown(GuestAccess.clear);
  Future<void> mount(WidgetTester tester) async {
    await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<AnalyticsController>(create: (_) => analytics)
        ],
        child: MaterialApp(home: Scaffold(body: Builder(builder: (context) {
          flow = ShowDetailActionFlow(context: context, data: data);
          return const SizedBox();
        })))));
  }

  testWidgets(
      'new TV bookmark confirms only after save and offers optional setup',
      (tester) async {
    auth.account = auth.account!.copyWith(completedSetup: false);
    GuestAccess.bookmarkSetupPath = '/shows/1';
    await mount(tester);
    gate = Completer<http.Response>();
    final saving = flow.toggleWatchlist(offerUndo: false);
    await tester.pump();
    expect(data.inWatchlist, false);
    expect(find.text('Set up Flixie'), findsNothing);
    gate!.complete(http.Response('{}', 200));
    await saving;
    await tester.pump();
    expect(data.inWatchlist, true);
    expect(auth.account!.completedSetup, false);
    expect(
        find.text('${data.show!.name} is on your watchlist'), findsOneWidget);
    expect(find.text('Set up Flixie'), findsOneWidget);
  });
  testWidgets('watchlist remains usable at favourites capacity',
      (tester) async {
    auth.account = auth.account!
        .copyWith(favoriteShows: List.generate(10, (i) => {'showId': i + 20}));
    await mount(tester);
    await flow.toggleWatchlist(offerUndo: false);
    await tester.pump();
    expect(requests.length, 1);
    expect(data.inWatchlist, true);
    expect(auth.account!.showWatchlist!.length, 1);
    expect(auth.changes, 1);
    expect(find.text('Added to watchlist'), findsOneWidget);
  });
  testWidgets('favourites limit is checked before attempting a favourite save',
      (tester) async {
    auth.account = auth.account!
        .copyWith(favoriteShows: List.generate(10, (i) => {'showId': i + 20}));
    await mount(tester);
    await flow.toggleFavorite();
    await tester.pump();
    expect(requests, isEmpty);
    expect(data.isFavorite, false);
    expect(find.textContaining('10'), findsWidgets);
  });
  testWidgets(
      'late save cannot update a different account or show a success toast',
      (tester) async {
    await mount(tester);
    gate = Completer();
    final pending = flow.toggleWatchlist();
    await tester.pump();
    auth.select('other');
    gate!.complete(http.Response('{}', 200));
    await pending;
    await tester.pump();
    expect(auth.updates, 0);
    expect(data.inWatchlist, false);
    expect(find.text('Added to watchlist'), findsNothing);
    service.full['1:other']!.complete(const TvShow(id: 1, name: 'Other'));
    await tester.pump();
  });
  testWidgets('24 released episodes take one batch and one guarded Undo',
      (tester) async {
    final episodes = List.generate(
        24,
        (i) => TvEpisode(
            id: i + 1,
            seasonNumber: 1,
            episodeNumber: i + 1,
            name: 'Episode ${i + 1}',
            airDate: '2020-01-01'));
    data.show = TvShow(
        id: 1,
        name: 'The Newsroom',
        supportsEpisodeBatch: true,
        episodes: episodes);
    await mount(tester);
    const revision = '2026-12-01T12:00:00.000Z';
    gate = Completer()
      ..complete(http.Response(
          jsonEncode({
            'episodeIds': episodes.map((e) => e.id).toList(),
            'revision': revision,
          }),
          200));
    await flow.applySeasonProgress('viewer', 1, 1, episodes, true);
    await tester.pump();
    expect(requests.single.method, 'PATCH');
    expect(requests.single.url.path, '/users/viewer/shows/1/episodes/progress');
    final body = jsonDecode(requests.single.body);
    expect(body['action'], 'mark');
    expect(body['episodes'], hasLength(24));
    expect(body['watchedAt'], isNotNull);
    expect(data.show!.episodes.every((e) => e.watched), isTrue);
    expect(analytics.watched, hasLength(24));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Undo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(requests, hasLength(2));
    final undo = jsonDecode(requests.last.body);
    expect(undo['revision'], revision);
    expect(undo['action'], 'undo');
    expect(undo['restoreWatched'], false);
    expect(data.show!.episodes.every((e) => !e.watched), isTrue);
    expect(analytics.watched, hasLength(24));
  });

  testWidgets('stale batch never falls through to individual writes',
      (tester) async {
    const episode = TvEpisode(
        id: 1,
        seasonNumber: 1,
        episodeNumber: 1,
        name: 'Pilot',
        airDate: '2020-01-01');
    data.show = const TvShow(
        id: 1,
        name: 'The Newsroom',
        supportsEpisodeBatch: true,
        episodes: [episode]);
    await mount(tester);
    gate = Completer()..complete(http.Response('{"message":"changed"}', 409));
    service.full['1:viewer'] = Completer<TvShow>()
      ..complete(const TvShow(id: 1, name: 'Refreshed progress'));
    await flow.applySeasonProgress('viewer', 1, 1, [episode], true);
    await tester.pump();
    expect(requests.single.url.path, endsWith('/episodes/progress'));
    expect(data.updatingSeasonNumbers, isEmpty);
    expect(service.calls['details'], 2);
    expect(data.show!.name, 'Refreshed progress');
    expect(analytics.watched, isEmpty);
  });

  testWidgets('episode save updates progress and Undo restores original date',
      (tester) async {
    final oldDate = DateTime.utc(2026, 9, 1);
    final episode = TvEpisode(
        id: 1,
        seasonNumber: 1,
        episodeNumber: 1,
        name: 'Pilot',
        watched: true,
        watchedAt: oldDate);
    data.show = TvShow(id: 1, name: 'Alien: Earth', episodes: [episode]);
    await mount(tester);
    await flow.setEpisodeWatched(episode, false);
    await tester.pump();
    expect(data.show!.episodes.single.watched, false);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Undo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(data.show!.episodes.single.watched, true);
    expect(data.show!.episodes.single.watchedAt, oldDate);
    expect(analytics.watched,
        isEmpty); // Unwatch and its Undo are not new watches.
    expect(
        jsonDecode(requests.last.body)['watchedAt'], oldDate.toIso8601String());
  });
  testWidgets(
      'season partial failure keeps successful subset and Undo only changes it',
      (tester) async {
    final episodes = [
      const TvEpisode(id: 1, seasonNumber: 1, episodeNumber: 1, name: 'Pilot'),
      const TvEpisode(id: 2, seasonNumber: 1, episodeNumber: 2, name: 'Second')
    ];
    data.show = TvShow(id: 1, name: 'Alien: Earth', episodes: episodes);
    failSecond = true;
    await mount(tester);
    await flow.applySeasonProgress('viewer', 1, 1, episodes, true);
    await tester.pump();
    expect(data.show!.episodes.first.watched, true);
    expect(data.show!.episodes.last.watched, false);
    expect(analytics.watched, [1]); // Failed episode 2 must not convert.
    final before = requests.length;
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Undo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(requests.length, before + 1);
    expect(analytics.watched, [1]); // Undo must not emit another watch.
    expect(data.show!.episodes.first.watched, false);
    expect(data.show!.episodes.last.watched, false);
  });
  testWidgets(
      'catch up preserves watched history and excludes selected episode with Undo',
      (tester) async {
    final oldDate = DateTime.utc(2026, 1, 1);
    final episodes = List.generate(
        5,
        (i) => TvEpisode(
            id: i + 1,
            seasonNumber: 1,
            episodeNumber: i + 1,
            name: 'Episode ${i + 1}',
            airDate: '2020-01-01',
            watched: i == 0,
            watchedAt: i == 0 ? oldDate : null));
    data.show = TvShow(id: 1, name: 'The OA', episodes: episodes);
    await mount(tester);
    await flow.catchUpToEpisode(episodes.last, includeSelected: false);
    await tester.pump();
    expect(requests.length, 3);
    for (final request in requests) {
      expect(jsonDecode(request.body)['recordWatchDate'], false);
    }
    expect(data.show!.episodes.take(4).every((e) => e.watched), true);
    expect(data.show!.episodes.last.watched, false);
    expect(data.show!.episodes.first.watchedAt, oldDate);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(data.show!.episodes.where((e) => e.watched).length, 1);
    expect(data.show!.episodes.first.watchedAt, oldDate);
  });

  testWidgets('duplicate episode saves coalesce by busy state', (tester) async {
    const episode =
        TvEpisode(id: 1, seasonNumber: 1, episodeNumber: 1, name: 'Pilot');
    data.show = const TvShow(id: 1, name: 'Alien', episodes: [episode]);
    await mount(tester);
    gate = Completer();
    final pending = flow.setEpisodeWatched(episode, true);
    await tester.pump();
    await flow.setEpisodeWatched(episode, true);
    expect(requests.length, 1);
    gate!.complete(http.Response('{}', 200));
    await pending;
    expect(data.updatingEpisodeIds, isEmpty);
  });
  testWidgets('successful new episode emits once after persistence',
      (tester) async {
    const episode =
        TvEpisode(id: 10, seasonNumber: 1, episodeNumber: 1, name: 'Pilot');
    data.show = const TvShow(id: 1, name: 'Alien: Earth', episodes: [episode]);
    await mount(tester);
    gate = Completer<http.Response>();
    final pending = flow.setEpisodeWatched(episode, true);
    await tester.pump();
    expect(analytics.watched, isEmpty);
    gate!.complete(http.Response('{}', 200));
    await pending;
    expect(analytics.watched, [10]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(analytics.watched, [10]);
  });

  for (final (platform, size, inset, scale) in [
    (TargetPlatform.android, const Size(412, 914), 48.0, 1.0),
    (TargetPlatform.android, const Size(800, 360), 24.0, 1.6),
    (TargetPlatform.iOS, const Size(390, 844), 34.0, 1.0),
  ]) {
    testWidgets('show rating keeps Save reachable on $platform at $size',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.view.padding = FakeViewPadding(top: 24, bottom: inset);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      data.userRating = 8;
      await mount(tester);
      flow.showRatingSheet();
      await tester.pumpAndSettle();

      final score = find.text('10');
      await tester.ensureVisible(score);
      await tester.tap(score);
      await tester.pumpAndSettle();
      final save = find.widgetWithText(FilledButton, 'Save rating');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      final bottomGap = size.height - tester.getBottomRight(save).dy;
      expect(bottomGap,
          closeTo(platform == TargetPlatform.android ? inset + 24 : 24, .01));
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(data.userRating, 10);
      expect(save, findsNothing);
    }, variant: TargetPlatformVariant.only(platform));
  }

  testWidgets('rating response preserves episode runtime and progress metadata',
      (tester) async {
    const episode = TvEpisode(
        id: 1, seasonNumber: 1, episodeNumber: 1, name: 'Pilot', watched: true);
    data.show = const TvShow(
        id: 1, name: 'Alien: Earth', episodeRuntime: 50, episodes: [episode]);
    await mount(tester);
    await flow.setUserRating(9, offerUndo: false);
    await tester.pump();
    expect(data.userRating, 9);
    expect(data.show!.voteAverage, 8.5);
    expect(data.show!.episodeRuntime, 50);
    expect(data.show!.episodes.single.watched, true);
  });
}
