import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/movies/data/movie_list_detail_service.dart';

void main() {
  tearDown(() => ApiClient.useClientForTesting(null));
  test('older editor-only metadata falls back to an authorized readable list',
      () async {
    final methods = <String>[];
    final client = MockClient((r) async {
      methods.add(r.method);
      expect(r.url.path, startsWith('/users/owner/'));
      if (r.url.path.endsWith('/members')) {
        return http.Response('{"error":"Not found"}', 404);
      }
      expect(r.url.path, endsWith('/list/items'));
      return http.Response(
          jsonEncode({
            'list': {
              'id': 'list',
              'name': 'Big-screen nights',
              'visibility': 'PUBLIC'
            },
            'items': []
          }),
          200);
    });
    addTearDown(client.close);
    ApiClient.useClientForTesting(client);
    final result =
        await const MovieListDetailService().members('owner', 'list');
    expect(result.name, 'Big-screen nights');
    expect(result.ownerId, 'owner');
    expect(result.canEdit, isFalse);
    expect(result.canManageMembers, isFalse);
    expect(result.canLeave, isFalse);
    expect(result.members, isEmpty);
    expect(methods.every((m) => m == 'GET'), isTrue);
  });
  for (final denied in ['private', 'wrong-list', 'revoked', 'signed-out']) {
    test('$denied never becomes readable or editable through the fallback',
        () async {
      var contents = 0;
      final client = MockClient((r) async {
        if (r.url.path.endsWith('/members')) {
          return http.Response('{}', denied == 'signed-out' ? 401 : 403);
        }
        contents++;
        if (denied == 'revoked') return http.Response('{}', 403);
        return http.Response(
            jsonEncode({
              'list': {
                'id': denied == 'wrong-list' ? 'other-list' : 'list',
                'name': 'Private',
                'visibility': denied == 'private' ? 'PRIVATE' : 'PUBLIC',
              }
            }),
            200);
      });
      addTearDown(client.close);
      ApiClient.useClientForTesting(client);
      await expectLater(const MovieListDetailService().members('owner', 'list'),
          throwsA(isA<ApiException>()));
      expect(contents, denied == 'signed-out' ? 0 : 1);
    });
  }
}
