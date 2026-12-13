import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/features/home/data/home_continue_watching_data_service.dart';
import 'package:flixie_app/features/home/models/home_episode_progress.dart';
import 'package:flixie_app/features/home/presentation/controllers/home_continue_watching_controller.dart';
import 'package:flixie_app/features/movies/data/season_rating_reminder_store.dart';
import 'package:flixie_app/features/movies/presentation/controllers/show_detail_controller.dart';
import 'package:flixie_app/features/movies/presentation/show_detail_action_flow.dart';
import 'package:flixie_app/models/show.dart';
import '../../support/season_rating_reminder_fixture.dart';

class _CompletionService extends HomeContinueWatchingDataService {
  TvShow show = reminderShow(complete: false);
  bool fail = false;
  @override
  Future<HomeEpisodeSnapshot> load(String owner, int id) async =>
      HomeEpisodeSnapshot(show, supportsQuickActions: true);
  @override
  Future<String> log(String owner, int id, int episodeId,
      {DateTime? watchedAt}) async {
    if (fail) throw StateError('Fictional failed progress');
    final episode =
        show.episodesForSeason(1).singleWhere((e) => e.id == episodeId);
    show = show
        .withEpisodeProgress({episodeId: episode.withWatched(true, watchedAt)});
    return '2026-12-10T12:00:00.000Z';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const owner = 'fictional-season-casey';
  final store = SeasonRatingReminderStore.shared;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiClient.setToken('fictional-season-token');
  });
  tearDown(() {
    ApiClient.useClientForTesting(null);
    ApiClient.setToken(null);
  });
  for (final applied in [true, false]) {
    test('Home finale save offers a season; conditional Undo applied=$applied',
        () async {
      final service = _CompletionService();
      final controller = HomeContinueWatchingController(
          currentUserId: () => owner, service: service);
      addTearDown(controller.dispose);
      controller.sync(owner, 95396, 0);
      await Future<void>.delayed(Duration.zero);
      final saved = await controller.save(109);
      expect(saved!.saved, 1);
      expect((await store.pending(owner))!.seasonNumber, 1);
      final bodies = <Map<String, dynamic>>[];
      ApiClient.useClientForTesting(MockClient((request) async {
        expect(request.url.path,
            '/users/$owner/shows/95396/episodes/109/progress');
        bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response(jsonEncode({'applied': applied}), 200);
      }));
      final restored = await const HomeContinueWatchingDataService()
          .undo(saved.undo, isCurrent: () => true);
      expect(restored, applied ? 1 : 0);
      expect(bodies.single,
          {'watched': false, 'expectedUpdatedAt': '2026-12-10T12:00:00.000Z'});
      expect(await store.pending(owner), applied ? isNull : isNotNull);
    });
  }
  test('failed Home finale does not offer a completed season', () async {
    final service = _CompletionService()..fail = true;
    final controller = HomeContinueWatchingController(
        currentUserId: () => owner, service: service);
    addTearDown(controller.dispose);
    controller.sync(owner, 95396, 0);
    await Future<void>.delayed(Duration.zero);
    expect((await controller.save(109))!.failed, 1);
    expect(await store.pending(owner), isNull);
  });
  testWidgets('overlapping final episode saves still produce one completion',
      (t) async {
    final auth = ReminderAuth();
    final original = reminderShow(complete: false);
    final penultimate = original.episodesForSeason(1)[7];
    final data = ShowDetailController(auth: auth)
      ..show = original
          .withEpisodeProgress({108: penultimate.withWatched(false, null)});
    var writes = 0;
    ApiClient.useClientForTesting(MockClient((request) async {
      expect(request.method, 'PATCH');
      writes++;
      return http.Response('{}', 200);
    }));
    Future<void>? pending;
    await t.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          Provider<AnalyticsController?>.value(value: null),
        ],
        child: MaterialApp(
            home: Scaffold(
                body: Builder(
                    builder: (context) => TextButton(
                        onPressed: () {
                          final flow = ShowDetailActionFlow(
                              context: context, data: data);
                          final episodes = data.show!.episodesForSeason(1);
                          pending = Future.wait([
                            flow.setEpisodeWatched(episodes[7], true),
                            flow.setEpisodeWatched(episodes[8], true),
                          ]).then((_) {});
                        },
                        child: const Text('Log last two')))))));
    await t.tap(find.text('Log last two'));
    await t.pumpAndSettle();
    await pending;
    expect(writes, 2);
    expect(data.show!.episodesForSeason(1).every((e) => e.watched), isTrue);
    expect((await store.pending(owner))!.seasonNumber, 1);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    data.dispose();
    auth.dispose();
  });
  for (final bulk in [false, true]) {
    testWidgets(
        'show ${bulk ? 'season' : 'episode'} completion records invitation and Undo clears it',
        (t) async {
      final auth = ReminderAuth();
      final data = ShowDetailController(auth: auth)
        ..show = reminderShow(complete: false);
      final requests = <Map<String, dynamic>>[];
      ApiClient.useClientForTesting(MockClient((request) async {
        expect(request.method, 'PATCH');
        requests.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response('{}', 200);
      }));
      await t.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            Provider<AnalyticsController?>.value(value: null),
          ],
          child: MaterialApp(
              home: Scaffold(
                  body: Builder(
                      builder: (context) => TextButton(
                          onPressed: () {
                            final flow = ShowDetailActionFlow(
                                context: context, data: data);
                            final episode =
                                data.show!.episodesForSeason(1).last;
                            if (bulk) {
                              flow.applySeasonProgress(
                                  owner, 95396, 1, [episode], true);
                            } else {
                              flow.setEpisodeWatched(episode, true);
                            }
                          },
                          child: const Text('Log finale')))))));
      await t.tap(find.text('Log finale'));
      await t.pumpAndSettle();
      expect((await store.pending(owner))!.seasonNumber, 1);
      expect(data.show!.episodesForSeason(1).last.watched, true);
      await t.tap(find.text('Undo'));
      await t.pumpAndSettle();
      expect(await store.pending(owner), isNull);
      expect(requests.map((b) => b['watched']), [true, false]);
      expect(data.show!.episodesForSeason(1).last.watched, false);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      data.dispose();
      auth.dispose();
    });
  }
}
