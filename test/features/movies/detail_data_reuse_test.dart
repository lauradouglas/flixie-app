import 'dart:async';
import 'dart:convert';

import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/features/movies/data/show_detail_service.dart';
import 'package:flixie_app/features/movies/data/show_service.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watchlist_actions_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../support/api_fixture.dart';

http.Response selected(int id) => http.Response(
    jsonEncode({
      'watchProviders': [
        {'id': id, 'providerName': 'Disney Plus'}
      ],
    }),
    200);

void main() {
  test('a new watch cannot reuse the history request from before the save',
      () async {
    final gate = Completer<http.Response>();
    var reads = 0;
    useApiFixture(MockClient((request) async {
      const entry =
          '{"id":"new","movieId":348,"userId":"viewer","removed":false}';
      if (request.method == 'POST') return http.Response(entry, 200);
      if (++reads == 1) return gate.future;
      return http.Response('[$entry]', 200);
    }));
    final before = UserService.getMovieWatchHistory('viewer', 348);
    await UserService.logMovieWatch(
        'viewer', const LogMovieWatchRequest(movieId: 348));
    final after = UserService.getMovieWatchHistory('viewer', 348);
    gate.complete(http.Response('[]', 200));
    expect(await before, isEmpty);
    expect((await after).single.id, 'new');
    expect(reads, 2);
  });

  tearDown(() {
    UserService.clearViewerProviders();
    ShowService.clearSummaryCache();
  });

  test(
      'film and TV share viewer services, preserving name matching and separating accounts and sessions',
      () async {
    final paths = <String>[];
    useApiFixture(MockClient((request) async {
      paths.add(request.url.path);
      return selected(paths.length);
    }));
    const movies = WatchlistActionsController.instance;
    const shows = ShowDetailService();
    expect((await movies.getUserWatchProviders('viewer')).single.id, 1);
    expect((await shows.userProviders('viewer')).single.matchKey, 'disneyplus');
    expect(paths, ['/users/viewer/watch-providers']);
    expect((await shows.userProviders('other')).single.id, 2);
    ApiClient.setToken(null);
    expect((await shows.userProviders('other')).single.id, 3);
    expect(paths, hasLength(3));
  });

  test(
      'saving providers supersedes an in-flight read, and failures stay retryable',
      () async {
    final gate = Completer<http.Response>();
    var reads = 0;
    useApiFixture(MockClient((request) async {
      if (request.method == 'PUT') return http.Response('{}', 200);
      reads++;
      if (reads == 1) return gate.future;
      if (reads == 2) return http.Response('{"message":"offline"}', 503);
      return selected(8);
    }));
    const service = ShowDetailService();
    final old = service.userProviders('viewer');
    await UserService.updateUserWatchProviders('viewer', [8]);
    await expectLater(
        service.userProviders('viewer'), throwsA(isA<ApiException>()));
    expect((await service.userProviders('viewer')).single.id, 8);
    gate.complete(selected(99));
    await old;
    expect((await service.userProviders('viewer')).single.id, 8);
    expect(reads, 3);
  });

  test('compact detail metadata never hides the library episode runtime',
      () async {
    final paths = <String>[];
    useApiFixture(MockClient((request) async {
      paths.add(request.url.path);
      if (request.method == 'POST') {
        return http.Response(
            '[{"id":101,"name":"Alien: Earth","episodeRuntime":48}]', 200);
      }
      return http.Response('{"id":101,"name":"Alien: Earth"}', 200);
    }));
    await ShowService.getShowSummary(101);
    expect(ShowService.cachedSummary(101), isNull);
    expect((await ShowService.getShowsByIds([101])).single.episodeRuntime, 48);
    expect((await ShowService.getShowSummary(101)).episodeRuntime, 48);
    expect(paths, ['/shows/id/101', '/shows/by-ids']);
  });

  test(
      'repeat TV opens reuse public metadata but always read fresh episode progress',
      () async {
    var summaries = 0, details = 0;
    useApiFixture(MockClient((request) async {
      if (request.url.queryParameters['summary'] == 'true') {
        summaries++;
      } else {
        details++;
        expect(request.url.queryParameters['userId'], 'viewer');
      }
      return http.Response('{"id":101,"name":"Alien: Earth"}', 200);
    }));
    const service = ShowDetailService();
    for (var i = 0; i < 2; i++) {
      await service.summary(101);
      await service.details(101, 'viewer');
    }
    expect(summaries, 1);
    expect(details, 2);
    ShowService.clearSummaryCache();
    await service.summary(101);
    expect(summaries, 2);
  });
}
