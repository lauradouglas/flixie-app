import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flixie_app/core/api/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:flixie_app/features/library_import/data/library_import_controller.dart';
import 'package:flixie_app/features/library_import/data/library_import_parser.dart';

import 'import_test_support.dart';

class CountWrites extends InMemorySharedPreferencesStore {
  CountWrites() : super.withData({});
  int writes = 0;
  @override
  Future<bool> setValue(String type, String key, Object value) async {
    writes++;
    return super.setValue(type, key, value);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final size in [
    1000,
    if (const bool.fromEnvironment('IMPORT_MAX_ROWS')) 30000
  ]) {
    test('$size IMDb ratings match, commit and restore in batches of 25',
        () async {
      final batches = size ~/ 25;
      SharedPreferences.setMockInitialValues({});
      final directory = useImportDirectory();
      final store = CountWrites();
      final platform = SharedPreferencesStorePlatform.instance;
      SharedPreferencesStorePlatform.instance = store;
      addTearDown(() => SharedPreferencesStorePlatform.instance = platform);
      final csv =
          StringBuffer('Const,Your Rating,Date Rated,Title,Title Type,Year\n');
      for (var i = 1; i <= size; i++) {
        csv.writeln('tt${1000000 + i},9,2024-03-01,Alien $i,movie,1979');
      }
      final data = parseLibraryImport([
        LibraryImportFile(
            'ratings.csv', Uint8List.fromList(utf8.encode(csv.toString())))
      ]);
      final actions = <String>[];
      ApiClient.useClientForTesting(MockClient((request) async {
        expect(request.method, 'POST');
        final action = request.url.pathSegments.last;
        expect(request.url.path, '/users/me/library-import/$action');
        actions.add(action);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final rows = body['rows'] as List;
        expect(body['userId'], 'fixture');
        expect(rows, hasLength(25));
        final results = rows.map((row) {
          if (action == 'resolve-batch') {
            expect(row.keys,
                unorderedEquals(['title', 'year', 'imdbId', 'mediaType']));
            final match = {
              'id': int.parse(row['imdbId'].substring(2)),
              'mediaType': 'movie',
              'title': row['title']
            };
            return {
              'match': match,
              'candidates': List.filled(size == 1000 ? 1 : 12, match)
            };
          }
          expect(
              row.keys,
              unorderedEquals(
                  ['id', 'rating', 'ratingDate', 'mediaType', 'watchlist']));
          expect(row['rating'], 9);
          expect(row['ratingDate'], '2024-03-01');
          return {'rating': 'added', 'watchlist': null};
        }).toList();
        return http.Response(jsonEncode({'results': results}), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }));
      addTearDown(() => ApiClient.useClientForTesting(null));
      final controller =
          LibraryImportController(userId: 'fixture', isCurrentUser: () => true);
      await controller.setData(data);
      await controller.resolve();
      await controller.commit();
      expect(controller.doneCount, size);
      expect(actions, [
        ...List.filled(batches, 'resolve-batch'),
        ...List.filled(batches, 'commit-batch')
      ]);
      expect(store.writes, 0);
      final journal =
          directory.listSync(recursive: true).whereType<File>().single;
      final records = journal.readAsLinesSync();
      // Revision, initial preview, selected categories and bounded deltas.
      expect(records.length, 3 + 2 * batches);
      for (final line in records.skip(2)) {
        final delta = jsonDecode(line) as Map;
        expect(delta, isNot(contains('rows')));
        expect((delta['changes'] as Map).length, lessThanOrEqualTo(25));
      }
      final restored =
          LibraryImportController(userId: 'fixture', isCurrentUser: () => true);
      await restored.restore();
      expect(restored.doneCount, size);
      expect(restored.data!.rows.last.match!['id'], 1000000 + size);
    });
  }
}
