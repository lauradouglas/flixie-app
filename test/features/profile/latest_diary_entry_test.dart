import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import '../../support/api_fixture.dart';

void main() {
  test(
      'latest diary asks for bounded preview and safely handles an older full-list response',
      () async {
    useApiFixture(MockClient((request) async {
      expect(request.url.path, '/users/viewer/movie/watches');
      expect(request.url.queryParameters, {'preview': 'latest'});
      Map<String, Object?> entry(String id, String created, String? watched,
              {String user = 'viewer', bool removed = false}) =>
          {
            'id': id,
            'userId': user,
            'movieId': 348,
            'createdAt': created,
            'watchedAt': watched,
            'removed': removed,
          };
      return http.Response(
          jsonEncode([
            entry('previous', '2026-11-01', '2026-11-01'),
            entry('backdated', '2026-11-11', '2020-04-03'),
            entry('removed', '2026-11-12', null, removed: true),
            entry('foreign', '2026-11-13', null, user: 'another-viewer'),
          ]),
          200);
    }));
    final entry = await UserService.getLatestDiaryEntry('viewer');
    expect(entry?.id, 'backdated');
    expect(entry?.watchedAt, '2020-04-03');
  });
}
