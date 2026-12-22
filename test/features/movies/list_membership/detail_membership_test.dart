import 'dart:convert';

import 'package:flixie_app/features/movies/data/show_detail_service.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../support/api_fixture.dart';

void main() {
  test(
      'show detail checks 15 lists without downloading their contents, then rereads after removal',
      () async {
    final paths = <String>[];
    var ids = ['list-7', 'removed', 'inaccessible'];
    useApiFixture(MockClient((request) async {
      final path = request.url.path;
      paths.add(path);
      if (path.endsWith('/lists/containing/show/11')) {
        return http.Response(jsonEncode({'listIds': ids}), 200);
      }
      if (path.endsWith('/lists')) {
        return http.Response(
            jsonEncode([
              for (var index = 0; index < 15; index++)
                {
                  'id': 'list-$index',
                  'name': 'Alien $index',
                  'userId': 'friend',
                  'visibility': 'FRIENDS',
                  'previewPosterUrls': ['/alien.jpg'],
                  'itemCount': 3,
                },
              {'id': 'removed', 'removed': true}
            ]),
            200);
      }
      throw StateError('Unexpected list read: $path');
    }));
    const service = ShowDetailService();
    final lists = await service.containingLists('viewer', 11);
    expect(paths, hasLength(2));
    expect(paths.where((path) => path.endsWith('/items')), isEmpty);
    expect(lists.single.id, 'list-7');
    expect(lists.single.name, 'Alien 7');
    expect(lists.single.visibility, 'FRIENDS');
    expect(lists.single.userId, 'friend');
    expect(lists.single.itemCount, 3);
    expect(lists.single.previewPosterUrls, ['/alien.jpg']);
    paths.clear();
    ids = [];
    expect(await service.containingLists('viewer', 11), isEmpty);
    expect(paths.single, endsWith('/lists/containing/show/11'));
  });

  test('a film with no memberships skips the overview', () async {
    final paths = <String>[];
    useApiFixture(MockClient((request) async {
      paths.add(request.url.path);
      return http.Response('{"listIds":[]}', 200);
    }));
    expect(await UserService.getMyListsContainingMovie('viewer', 11), isEmpty);
    expect(paths.single, endsWith('/lists/containing/movie/11'));
  });
}
