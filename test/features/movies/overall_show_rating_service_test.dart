import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/movies/data/overall_show_rating_service.dart';

void main() {
  tearDown(() {
    ApiClient.useClientForTesting(null);
    ApiClient.setToken(null);
  });
  test(
      'overall score uses its existing actor-bound API and retains recommendation',
      () async {
    final requests = <http.Request>[];
    ApiClient.setToken('fictional-overall-token');
    ApiClient.useClientForTesting(MockClient((request) async {
      requests.add(request);
      return http.Response(
          request.url.path.endsWith('/user/rating')
              ? '{"rating":8,"recommendation":"recommend"}'
              : '{}',
          200);
    }));
    const service = OverallShowRatingService();
    final current = await service.load(95396, 'fictional-casey');
    expect(current.score, 8);
    expect(current.recommendation, 'recommend');
    await service.save(95396, 'fictional-casey', 9,
        recommendation: current.recommendation);
    expect(requests.map((r) => r.url.path),
        ['/shows/95396/user/rating', '/shows/95396/add/rating']);
    expect(jsonDecode(requests.first.body), {'userId': 'fictional-casey'});
    expect(jsonDecode(requests.last.body), {
      'userId': 'fictional-casey',
      'rating': 9,
      'recommendation': 'recommend'
    });
    expect(requests.every((r) => r.method == 'POST'), isTrue);
  });
}
