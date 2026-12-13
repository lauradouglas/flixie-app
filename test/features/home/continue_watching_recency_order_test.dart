import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/movies/data/show_service.dart';
import 'package:flixie_app/features/home/data/continue_watching_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() {
    ApiClient.useClientForTesting(null);
    ApiClient.setToken(null);
  });
  test(
      'Home preserves server watch order through parsing and saved presentation',
      () async {
    SharedPreferences.setMockInitialValues({});
    ApiClient.setToken('fictional-recency-token');
    final source = [
      {
        'showId': 95396,
        'name': 'Severance',
        'lastWatchedAt': '2026-12-10T15:00:00Z',
        'lastAirDate': '2025-03-21'
      },
      {
        'showId': 15621,
        'name': 'The Newsroom',
        'lastWatchedAt': null,
        'lastAirDate': '2014-12-14'
      },
      {
        'showId': 157239,
        'name': 'Alien: Earth',
        'lastWatchedAt': '2026-12-09T15:00:00Z',
        'lastAirDate': '2026-12-10'
      },
    ];
    ApiClient.useClientForTesting(MockClient((request) async {
      expect(
          request.url.path, '/users/fictional-casey/shows/continue-watching');
      return http.Response(jsonEncode(source), 200);
    }));
    final cards = await ShowService.getContinueWatching('fictional-casey');
    expect(cards.map((card) => card.showId), [95396, 15621, 157239]);
    final store =
        ContinueWatchingStore(scope: 'http://recency-fixture.invalid');
    await store.write('fictional-casey', cards, isCurrent: () => true);
    final restored = await store.read('fictional-casey');
    expect(restored!.map((card) => card.showId), [95396, 15621, 157239]);
    expect(restored.every((card) => card.isCached), isTrue);
  });
}
