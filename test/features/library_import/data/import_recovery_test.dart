import 'dart:convert';
import 'dart:io';

import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/library_import/data/library_import_controller.dart';
import 'package:flixie_app/features/library_import/data/library_import_models.dart';
import 'package:flixie_app/features/library_import/data/library_import_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'import_test_support.dart';

LibraryImportData _fixture(int size, {bool matched = false}) =>
    LibraryImportData([
      for (var i = 1; i <= size; i++)
        LibraryImportRow(
            title: 'Alien $i',
            source: 'IMDb',
            rating: 8,
            watchlist: true,
            ratingDate: '2023-01-01')
          ..status = matched ? 'ready' : 'pending'
          ..match = matched ? _match(i) : null,
    ], [
      'Sample export'
    ]);

Map<String, dynamic> _match(int id) =>
    {'id': id, 'mediaType': 'movie', 'title': 'Alien $id'};

LibraryImportController _controller(
        {ImportRequest? request, String user = 'fixture'}) =>
    LibraryImportController(
        userId: user, isCurrentUser: () => true, request: request);

class _FailingStore extends MemoryImportStore {
  bool fail = true;
  @override
  Future<void> checkpoint(ImportPreview value, List<int> changed) async {
    if (fail && changed.isNotEmpty) {
      throw const FileSystemException('disk full');
    }
    await super.checkpoint(value, changed);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    directory = useImportDirectory();
  });

  test(
      'pause finishes only the current batch and resume skips acknowledged matches',
      () async {
    final calls = <String>[];
    late LibraryImportController controller;
    Future<Map<String, dynamic>> respond(
        String action, Map<String, dynamic> body) async {
      calls.add(action);
      final rows = body['rows'] as List;
      if (calls.length == 1) controller.pause();
      return {
        'results': [
          for (final row in rows)
            {
              'match': _match(int.parse(row['title'].split(' ').last)),
              'candidates': []
            },
        ]
      };
    }

    controller = _controller(request: respond);
    await controller.setData(_fixture(29));
    await controller.resolve();
    expect(calls, ['resolve-batch']);
    expect(controller.paused, isTrue);
    expect(controller.pendingCount, 4);
    controller.dispose();
    final restored = _controller(request: respond);
    await restored.restore();
    expect(restored.readyCount, 25);
    await restored.resolve();
    expect(calls, ['resolve-batch', 'resolve-batch']);
    expect(restored.readyCount, 29);
    expect(restored.data!.rows.last.match!['id'], 29);
  });

  test(
      'partial commit keeps successes, respects excluded fields and retries only missing rows',
      () async {
    final first = _controller(request: (action, body) async {
      expect(action, 'commit-batch');
      expect(body['userId'], 'fixture');
      expect(body['rows'], [
        for (var i = 1; i <= 4; i++)
          {'id': i, 'mediaType': 'movie', 'watchlist': true},
      ]);
      return {
        'results': [
          {'watchlist': 'added'},
          null,
          {'watchlist': 'kept'},
          null,
        ]
      };
    });
    await first.setData(_fixture(4, matched: true));
    first.includeRatings = false;
    await first.commit();
    expect(first.doneCount, 2);
    expect(first.error, isNotNull);
    final retried = <int>[];
    final second = _controller(request: (action, body) async {
      retried.add(body['id']);
      expect(body.containsKey('ratingDate'), isFalse);
      return {'watchlist': 'added'};
    });
    await second.restore();
    expect(second.includeRatings, isFalse);
    expect(second.doneCount, 2);
    expect(second.data!.rows[2].result!['watchlist'], 'kept');
    await second.commit();
    expect(retried, [2, 4]);
    expect(second.doneCount, 4);
    expect(second.error, isNull);
  });

  test(
      'missing batch API is probed once and legacy partial progress survives failure',
      () async {
    var probes = 0, calls = 0;
    final controller = _controller(request: (action, body) async {
      if (action == 'resolve-batch') {
        probes++;
        throw const ApiException(statusCode: 404, message: 'missing');
      }
      expect(action, 'resolve');
      expect(body['userId'], 'fixture');
      calls++;
      if (calls == 28) throw StateError('offline');
      return {
        'match': null,
        'candidates': [_match(calls)]
      };
    });
    await controller.setData(_fixture(30));
    await controller.resolve();
    expect(probes, 1);
    expect(calls, 28);
    expect(controller.error, isNotNull);
    final restored = _controller();
    await restored.restore();
    expect(restored.pendingCount, 3);
    expect(restored.data!.rows[26].status, 'review');
    expect(restored.data!.rows[26].candidates.single['id'], 27);
  });

  test('a lost or incomplete batch response never silently replays writes',
      () async {
    for (final lost in [true, false]) {
      var requests = 0;
      final controller = _controller(request: (action, body) async {
        requests++;
        if (lost) throw const ApiException(statusCode: 504, message: 'timeout');
        return {
          'results': [
            {'rating': 'kept', 'watchlist': 'added'}
          ]
        };
      });
      await controller.setData(_fixture(4, matched: true));
      await controller.commit();
      expect(controller.doneCount, 0);
      expect(controller.readyCount, 4);
      expect(controller.error, isNotNull);
      expect(requests, 1);
    }
  });

  test(
      'account switch keeps the in-flight batch with its owner and starts no next batch',
      () async {
    var active = true, requests = 0;
    final controller = LibraryImportController(
        userId: 'fixture',
        isCurrentUser: () => active,
        request: (action, body) async {
          active = false;
          requests++;
          return {
            'results': List.filled(25, {'rating': 'kept', 'watchlist': 'added'})
          };
        });
    await controller.setData(_fixture(30, matched: true));
    await controller.commit();
    expect(requests, 1);
    final other = _controller(user: 'other');
    await other.restore();
    expect(other.data, isNull);
    final owner = _controller();
    await owner.restore();
    expect(owner.doneCount, 25);
    expect(owner.readyCount, 5);
  });

  test('legacy migration, manual choices, torn last line, resume and clear',
      () async {
    final prefs = await SharedPreferences.getInstance();
    const key = 'library_import_v1_fixture';
    final data = _fixture(3, matched: true);
    data.rows.first.status = 'done';
    data.rows.first.result = {'rating': 'kept'};
    await prefs.setString(
        key, jsonEncode({...data.toJson(), 'includeWatchlist': false}));
    final controller = _controller();
    await controller.restore();
    expect(controller.doneCount, 1);
    expect(controller.includeWatchlist, isFalse);
    expect(controller.data!.notices, ['Sample export']);
    expect(prefs.containsKey(key), isFalse);
    await controller.select(controller.data!.rows[1], null);
    final file = directory.listSync(recursive: true).whereType<File>().single;
    final validSize = file.lengthSync();
    file.writeAsBytesSync([123, 34, 0xc3], mode: FileMode.append);
    final resumed = _controller();
    await resumed.restore();
    expect(resumed.data!.rows[1].status, 'skipped');
    expect(resumed.readyCount, 1);
    expect(file.lengthSync(), validSize);
    await resumed.select(resumed.data!.rows[2], _match(348));
    final reopened = _controller();
    await reopened.restore();
    expect(reopened.data!.rows[2].match!['id'], 348);
    await reopened.clear();
    expect(file.existsSync(), isFalse);
    expect(await LibraryImportStore('fixture').read(), isNull);
  });

  test('checkpoint failure after a server write keeps the row retryable',
      () async {
    final store = _FailingStore();
    var calls = 0;
    final controller = LibraryImportController(
        userId: 'fixture',
        isCurrentUser: () => true,
        store: store,
        request: (action, body) async {
          calls++;
          return {'rating': 'kept', 'watchlist': 'added'};
        });
    await controller.setData(_fixture(1, matched: true));
    await controller.commit();
    expect(controller.doneCount, 0);
    expect(controller.readyCount, 1);
    expect(controller.error, contains('storage'));
    store.fail = false;
    await controller.commit();
    expect(calls, 2);
    expect(controller.doneCount, 1);
    expect(controller.error, isNull);
  });

  test(
      'late replies cannot append to a replacement preview for the same account',
      () async {
    final newer = _controller();
    final older = _controller(request: (action, body) async {
      await newer.setData(_fixture(2));
      return {'rating': 'added', 'watchlist': 'added'};
    });
    await older.setData(_fixture(1, matched: true));
    await older.commit();
    final reopened = _controller();
    await reopened.restore();
    expect(reopened.pendingCount, 2);
    expect(reopened.doneCount, 0);
  });

  test('failed migration preserves the legacy preview', () async {
    final prefs = await SharedPreferences.getInstance();
    const key = 'library_import_v1_fixture';
    await prefs.setString(key, jsonEncode(_fixture(1).toJson()));
    final store = LibraryImportStore('fixture',
        directory: () async => throw const FileSystemException('unavailable'));
    await expectLater(store.read(), throwsA(isA<FileSystemException>()));
    expect(prefs.containsKey(key), isTrue);
  });
}
