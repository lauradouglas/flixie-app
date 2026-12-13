import 'dart:convert';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/home/data/home_continue_watching_data_service.dart';
import 'package:flixie_app/features/home/models/home_episode_progress.dart';
import 'package:flixie_app/features/movies/data/show_service.dart';

void main() {
  tearDown(() {
    ApiClient.useClientForTesting(null);
    ApiClient.setToken(null);
  });
  test('undated save and conditional Undo serialize the supported contract',
      () async {
    ApiClient.setToken('fictional-local-test-token');
    final bodies = <Map<String, dynamic>>[];
    ApiClient.useClientForTesting(MockClient((request) async {
      bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
      return http.Response(
          jsonEncode(bodies.length == 1
              ? {
                  'progress': {'updatedAt': '2026-11-12T12:00:00.000Z'}
                }
              : {'applied': false}),
          200);
    }));
    const service = HomeContinueWatchingDataService();
    final revision = await service.log('fixture', 15621, 3);
    expect(bodies.first, {'watched': true, 'recordWatchDate': false});
    final restored = await service.undo(
        HomeEpisodeUndo('fixture', 15621, {3: revision}),
        isCurrent: () => true);
    expect(restored, 0, reason: 'A later edit must survive Undo');
    expect(bodies.last, {'watched': false, 'expectedUpdatedAt': revision});
  });
  test('Undo sends no request after account changes', () async {
    var requests = 0;
    ApiClient.useClientForTesting(MockClient((request) async {
      requests++;
      return http.Response('{}', 200);
    }));
    expect(
        await const HomeContinueWatchingDataService().undo(
            const HomeEpisodeUndo(
                'fixture', 15621, {3: '2026-11-12T12:00:00Z'}),
            isCurrent: () => false),
        0);
    expect(requests, 0);
  });
  test('old show responses cannot enable quick actions', () async {
    ApiClient.useClientForTesting(MockClient((request) async =>
        http.Response(jsonEncode({'id': 15621, 'name': 'The Newsroom'}), 200)));
    final snapshot =
        await const HomeContinueWatchingDataService().load('fixture', 15621);
    expect(snapshot.supportsQuickActions, false);
  });

  test('a new progress list cannot coalesce with its pre-mutation request',
      () async {
    final old = Completer<http.Response>();
    var reads = 0;
    ApiClient.useClientForTesting(MockClient((request) {
      reads++;
      return reads == 1 ? old.future : Future.value(http.Response('[]', 200));
    }));
    final pending = ShowService.getContinueWatching('fixture');
    await Future<void>.delayed(Duration.zero);
    ShowService.invalidateContinueWatching();
    expect(await ShowService.getContinueWatching('fixture'), isEmpty);
    expect(reads, 2);
    old.complete(http.Response('[]', 200));
    await pending;
  });

  test('a post-invalidation read cannot share a pending stale show response',
      () async {
    final old = Completer<http.Response>();
    var reads = 0;
    ApiClient.useClientForTesting(MockClient((request) {
      reads++;
      return reads == 1
          ? old.future
          : Future.value(http.Response(
              jsonEncode({'id': 15621, 'name': 'Fresh Newsroom'}), 200));
    }));
    const service = HomeContinueWatchingDataService();
    final pending = service.load('fixture', 15621);
    await Future<void>.delayed(Duration.zero);
    service.invalidate();
    final fresh = await service.load('fixture', 15621);
    expect(fresh.show.name, 'Fresh Newsroom');
    expect(reads, 2);
    old.complete(
        http.Response(jsonEncode({'id': 15621, 'name': 'Old Newsroom'}), 200));
    await pending;
  });
}
