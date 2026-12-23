import 'dart:convert';
import 'dart:io';
import 'package:flixie_app/models/user.dart';

import 'package:flixie_app/features/offline_library/presentation/controllers/offline_library_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../support/api_fixture.dart';
import 'support/large_offline_library.dart';
import 'support/offline_library_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
      'manual sync from a compact profile requests only saved titles and diary',
      () async {
    final directory = await Directory.systemTemp.createTemp('diary-partial-');
    final store = CountingOfflineStore(directory);
    final auth = OfflineFixtureAuth(
        user: User.fromJson({
      'id': 'fictional-casey',
      'username': 'Casey',
      'email': '',
      'completedSetup': true,
      'externalId': 'owner'
    }));
    final paths = <String>[];
    useApiFixture(MockClient((request) async {
      paths.add(request.url.path);
      if (request.url.path.endsWith('/watchlists')) {
        expect(request.url.queryParameters['includeDetails'], 'true');
        return http.Response(
            jsonEncode({
              'movieWatchlistWithWatchedStatus': [
                {
                  'id': 'saved',
                  'movieId': 348,
                  'movie': {'id': 348, 'title': 'Alien'},
                  'watched': false,
                  'removed': false
                }
              ],
              'showWatchlistWithWatchedStatus': [
                {
                  'id': 'series',
                  'showId': 348,
                  'show': {'id': 348, 'name': 'Alien: Earth'},
                  'watched': false,
                  'removed': false
                }
              ],
            }),
            200);
      }
      return http.Response(jsonEncode([offlineDiaryEntry.toJson()]), 200);
    }));
    final controller = OfflineLibraryController(
        scope: 'test',
        currentIdentity: () => 'owner',
        store: store,
        posters: OfflineFixturePosters(),
        debounce: const Duration(days: 1))
      ..sync(auth);
    addTearDown(() async {
      controller.dispose();
      auth.dispose();
      await directory.delete(recursive: true);
    });
    await controller.refresh(includeProviders: false);
    expect(controller.notice, isNull);
    expect(paths, [
      '/users/fictional-casey/watchlists',
      '/users/fictional-casey/movie/watches'
    ]);
    expect(controller.snapshot!.titles, hasLength(2));
    expect(controller.snapshot!.diary.single.movieId, 348);
    expect(auth.dbUser!.hasLibrarySnapshot, isFalse);
  });

  test('a restored diary merges paged edits, rewatches and removals atomically',
      () async {
    final directory = await Directory.systemTemp.createTemp('diary-changes-');
    final store = CountingOfflineStore(directory);
    final auth = OfflineFixtureAuth();
    final user = auth.dbUser!.id;
    final first = DateTime.utc(2026, 12, 20);
    final second = first.add(const Duration(hours: 1));
    var step = 0;
    final requests = <Map<String, String>>[];
    Map<String, dynamic> entry(String id, int movieId) => {
          ...offlineDiaryEntry.toJson(),
          'id': id,
          'movieId': movieId,
        };
    useApiFixture(MockClient((request) async {
      expect(request.url.path, '/users/$user/movie/watches');
      requests.add(request.url.queryParameters);
      final data = <String, dynamic>{
        'userId': user,
        'checkpoint': second.toIso8601String(),
        'nextCursor': null,
        ...switch (step++) {
          0 => {
              'checkpoint': first.toIso8601String(),
              'items': [entry('a', 348), entry('b', 129), entry('c', 348)]
            },
          1 || 3 => {
              'nextCursor': 'b',
              'items': [
                {...entry('a', 348), 'notes': 'Updated on another device'},
                {'id': 'b', 'userId': user, 'removed': true},
              ]
            },
          2 => {
              'items': [
                {'id': 'foreign', 'userId': 'another', 'removed': true}
              ]
            },
          4 => {
              'items': [
                {...entry('d', 348), 'watchedAt': '2026-12-21T00:00:00Z'}
              ]
            },
          _ => {'items': []},
        }
      };
      return http.Response(jsonEncode(data), 200);
    }));
    OfflineLibraryController start() => OfflineLibraryController(
        scope: 'test',
        currentIdentity: () => 'owner',
        store: store,
        posters: OfflineFixturePosters(),
        debounce: const Duration(days: 1))
      ..sync(auth);
    var controller = start();
    addTearDown(() async {
      controller.dispose();
      auth.dispose();
      await directory.delete(recursive: true);
    });
    await controller.refresh(includeProviders: false);
    expect(controller.snapshot!.diaryCheckpoint, first);
    controller.dispose();
    controller = start();
    await controller.refresh(includeProviders: false);
    expect(controller.notice, contains('previous diary'));
    expect(controller.snapshot!.diaryCheckpoint, first);
    expect(controller.snapshot!.diary.map((e) => e.id),
        unorderedEquals(['a', 'b', 'c']));
    expect(store.writes, 1);
    await controller.refresh(includeProviders: false);
    expect(controller.notice, isNull);
    final saved = (await store.read('test', 'owner'))!;
    expect(saved.diary.map((e) => e.id), ['d', 'c', 'a']);
    expect(saved.diary.last.notes, 'Updated on another device');
    expect(saved.diaryCheckpoint, second);
    expect(saved.guestNames.keys, unorderedEquals(['a', 'c', 'd']));
    expect(saved.diary.every((e) => e.externalInvite == null), isTrue);
    expect(requests.first, {'sync': '1'});
    for (final i in [1, 2, 3, 4]) {
      expect(requests[i], {
        'sync': '1',
        'updatedAfter': first.toIso8601String(),
        if (i.isEven) 'cursor': 'b'
      });
    }
  });
}
