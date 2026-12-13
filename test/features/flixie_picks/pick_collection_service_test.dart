import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/flixie_picks/data/pick_collection_service.dart';
import 'presentation/controllers/pick_collection_controller_test.dart'
    show alien;

void main() {
  test(
      'watch-only article choice uses the existing watch endpoint with explicit unknown date and no score',
      () async {
    final bodies = <Map<String, dynamic>>[];
    ApiClient.useClientForTesting(MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/watch-requests/log-watch');
      final body = Map<String, dynamic>.from(jsonDecode(request.body));
      bodies.add(body);
      return http.Response(
          jsonEncode({
            'id': body['draftId'],
            'userId': 'fictional-reader',
            'movieId': 348
          }),
          200);
    }));
    addTearDown(() => ApiClient.useClientForTesting(null));
    const id = 'a0d760f3-d2ed-4a90-8fa0-b8b44d920001';
    await const PickCollectionService()
        .save('fictional-reader', alien, 'watched', null, id);
    expect(bodies.single['draftId'], id);
    expect(bodies.single.containsKey('watchedAt'), true);
    expect(bodies.single['watchedAt'], isNull);
    expect(bodies.single['rating'], isNull);
    expect(bodies.single['recommended'], isNull);
    expect(bodies.single['watchedAtCinema'], false);
  });
}
