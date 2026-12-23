import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import '../../support/api_fixture.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  test('measure frame builds while decoding large library responses', () async {
    final bytes = utf8.encode(jsonEncode({
      'films': List.generate(
          2000,
          (i) =>
              {'title': 'Amélie 🎬', 'movieId': i, 'poster': '/poster-$i.jpg'}),
    }));
    useApiFixture(MockClient((_) async => http.Response.bytes(bytes, 200,
        headers: {'content-type': 'application/json; charset=utf-8'})));
    runApp(const MaterialApp(home: Center(child: CircularProgressIndicator())));
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final builds = <int>[];
    void record(List<FrameTiming> batch) {
      builds.addAll(batch.map((frame) => frame.buildDuration.inMicroseconds));
    }

    SchedulerBinding.instance.addTimingsCallback(record);
    try {
      for (var i = 0; i < 20; i++) {
        final result = await ApiClient.get('/movies');
        expect(result['films'].length, 2000);
      }
      await Future<void>.delayed(const Duration(milliseconds: 180));
      builds.sort();
      // Only correctness is deterministic across test hosts.
      debugPrint(
          'LIBRARY_DECODE 20 x ${bytes.length} bytes, frames=${builds.length}, maxBuildUs=${builds.lastOrNull}');
    } finally {
      SchedulerBinding.instance.removeTimingsCallback(record);
      runApp(const SizedBox.shrink());
    }
  });
  test('large responses preserve UTF-8, ETags, writes and structured errors',
      () async {
    final films =
        List.generate(1200, (i) => {'title': 'Amélie 🎬', 'movieId': i});
    final success = utf8.encode(jsonEncode({'films': films}));
    expect(success.length, greaterThan(32768));
    useApiFixture(MockClient((request) async {
      final failure = request.url.path == '/error';
      return http.Response.bytes(
          failure
              ? utf8.encode(jsonEncode({'code': 'MISSING', 'detail': films}))
              : success,
          failure ? 404 : 200,
          headers: {
            'content-type': 'application/json; charset=utf-8',
            'etag': 'fixture-1'
          });
    }));
    final read = await ApiClient.getIfChanged('/movies');
    expect(read!.etag, 'fixture-1');
    expect(read.data['films'], films);
    expect((await ApiClient.post('/movies'))['films'], films);
    await expectLater(ApiClient.get('/error'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'MISSING')));
  });
}
