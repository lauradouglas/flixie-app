import 'dart:async';
import 'dart:convert';

import 'package:flixie_app/features/watchlist/presentation/controllers/watchlist_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../support/api_fixture.dart';
import 'watchlist_controller_test.dart' show FixtureAuth, drain;

class _Fits {
  final requests = <Map<String, dynamic>>[];
  int active = 0, peak = 0;
  Object? limit = 100;
  int? rejectLarge;
  Completer<void>? gate;

  Iterable<int> get sizes =>
      requests.map((body) => (body['titles'] as List).length);

  Future<http.Response> respond(http.Request request) async {
    expect(request.method, 'POST');
    expect(request.url.path, '/recommendations/watchlist-fit');
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    expect(body['batch'], isTrue);
    requests.add(body);
    final titles = (body['titles'] as List).cast<Map>();
    active++;
    if (active > peak) peak = active;
    await gate?.future;
    active--;
    if (titles.length > 25 && rejectLarge != null) {
      return http.Response('{"message":"Rejected"}', rejectLarge!);
    }
    return http.Response(
        jsonEncode({
          if (limit != null) 'maxTitles': limit,
          'message': body['request'],
          'results': [
            for (final title in titles)
              {
                ...title,
                'eligible': title['mediaType'] == 'movie',
                if (title['mediaType'] == 'show') 'unknownAvoids': ['violence'],
              }
          ]
        }),
        200);
  }
}

void main() {
  late FixtureAuth auth;
  late WatchlistController controller;
  late _Fits api;
  setUp(() {
    api = _Fits();
    useApiFixture(MockClient(api.respond));
    auth = FixtureAuth();
    controller = WatchlistController(auth: auth, scheduleAfterFrame: (_) {});
  });
  tearDown(() {
    controller.dispose();
    auth.dispose();
  });

  void start(int count) {
    auth.ids = List.generate(count, (i) => i + 1);
    controller.loadWatchlist();
    controller.updateFilters((f) {
      f.findingToday = true;
      f.request = 'funny';
      f.avoid = {'violence'};
    });
  }

  test('500 saved titles take seven reads and retain mixed-media exclusions',
      () async {
    auth.includeShow = true;
    final gate = api.gate = Completer<void>();
    start(499);
    await drain();
    expect(api.sizes, [25, 25]);
    gate.complete();
    await drain();
    expect(api.peak, 2);
    expect(api.sizes, [25, 25, 100, 100, 100, 100, 50]);
    expect(
        api.requests.every((body) =>
            body['request'] == 'funny' &&
            (body['avoid'] as List).single == 'violence'),
        isTrue);
    expect(controller.experienceError, isNull);
    expect(controller.experienceFits, hasLength(500));
    expect(controller.experienceFits['movie:1']!.eligible, isTrue);
    expect(controller.experienceFits['show:1']!.eligible, isFalse);
    expect(controller.hasUncheckedExclusions, isTrue);
    expect(controller.visibleItems, hasLength(499));
    controller.removeMovies({2});
    await drain();
    expect(api.requests, hasLength(7));
    expect(controller.experienceFits.containsKey('movie:2'), isFalse);
  });

  for (final limit in [null, 1000, '100']) {
    test('missing or unsupported limit ($limit) keeps 25-title reads',
        () async {
      api.limit = limit;
      start(111);
      await drain();
      expect(api.sizes, [25, 25, 25, 25, 11]);
      expect(controller.visibleItems, hasLength(111));
    });
  }

  test('an older server taking over resumes at the first unconfirmed title',
      () async {
    api.rejectLarge = 400;
    start(145);
    await drain();
    expect(api.sizes, [25, 25, 95, 25, 25, 25, 20]);
    expect(controller.experienceError, isNull);
    expect(controller.visibleItems, hasLength(145));
    expect((api.requests[3]['titles'] as List).first['id'], 51);
  });

  test('denied reads stay failed without falling back to smaller requests',
      () async {
    api.rejectLarge = 403;
    start(300);
    await drain();
    expect(api.sizes, [25, 25, 100, 100]);
    expect(controller.experienceError, isNotNull);
    expect(controller.experienceLoading, isFalse);
  });

  test('a late response cannot resume an obsolete filter run', () async {
    final gate = api.gate = Completer<void>();
    start(500);
    await drain();
    api.gate = null;
    controller.updateFilters((f) => f.request = 'romance');
    await drain();
    gate.complete();
    await drain();
    expect(api.requests.where((r) => r['request'] == 'funny'), hasLength(2));
    expect(controller.experienceMessage, 'romance');
    expect(controller.experienceFits, hasLength(500));
  });
}
