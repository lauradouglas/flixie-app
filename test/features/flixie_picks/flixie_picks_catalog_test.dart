import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/flixie_picks/data/flixie_picks_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() {
    ApiClient.useClientForTesting(null);
    ApiClient.setToken(null);
  });
  Future<Map<String, dynamic>> fixture() async =>
      Map<String, dynamic>.from((jsonDecode(await rootBundle.loadString(
              'assets/editorial/flixie_picks.json'))['posts'] as List)
          .single as Map);

  test(
      'published posts use the anonymous API, including new slugs and pagination',
      () async {
    final post = await fixture();
    post['slug'] = 'new-admin-post';
    final requests = <http.Request>[];
    ApiClient.setToken('must-not-be-sent');
    ApiClient.useClientForTesting(MockClient((request) async {
      requests.add(request);
      expect(request.headers['Authorization'], isNull);
      expect(request.method, 'GET');
      return http.Response(
          jsonEncode(request.url.path == '/picks'
              ? {
                  'items': [post],
                  'hasMore': true
                }
              : post),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    }));
    final catalog = FlixiePicksCatalog();
    expect((await catalog.load(page: 2)).single.slug, 'new-admin-post');
    expect(catalog.hasMore(2), isTrue);
    expect(requests.single.url.queryParameters['page'], '2');
    final article = (await catalog.load(slug: 'new-admin-post')).single;
    expect(article.films, hasLength(8));
    expect(requests.last.url.path, '/picks/new-admin-post');
  });

  test(
      'Home requests a single anonymous summary and never replaces the paged catalogue',
      () async {
    final post = await fixture();
    var now = DateTime(2026);
    final catalog = FlixiePicksCatalog(now: () => now);
    final requests = <Uri>[];
    ApiClient.setToken('private');
    ApiClient.useClientForTesting(MockClient((request) async {
      expect(request.headers['Authorization'], isNull);
      requests.add(request.url);
      return http.Response(
          jsonEncode({
            'items': [
              post,
              {...post, 'slug': 'another-pick'}
            ],
            'hasMore': true,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    }));
    expect(await catalog.loadPreview(), hasLength(1));
    expect(await catalog.loadPreview(), hasLength(1));
    expect(requests.single.queryParameters, {'summary': 'true', 'limit': '1'});
    expect(await catalog.load(), hasLength(2));
    expect(await catalog.load(), hasLength(2));
    expect(catalog.hasMore(1), isTrue);
    expect(requests.length, 2);
    expect(requests.last.queryParameters, {'page': '1'});
    now = now.add(const Duration(seconds: 30));
    await catalog.loadPreview();
    expect(requests.length, 3);
    catalog.invalidatePages();
    await catalog.loadPreview();
    expect(requests.length, 4);
  });

  test('withdrawn articles remain unavailable and outages can be retried',
      () async {
    final post = await fixture();
    var status = 404;
    ApiClient.useClientForTesting(MockClient((_) async => http.Response(
        jsonEncode(status == 200 ? post : {'error': 'Unavailable'}), status,
        headers: {'content-type': 'application/json; charset=utf-8'})));
    final catalog = FlixiePicksCatalog();
    expect(await catalog.load(slug: post['slug']), isEmpty);
    status = 503;
    await expectLater(
        catalog.load(slug: post['slug']), throwsA(isA<ApiException>()));
    status = 200;
    expect(
        (await catalog.load(slug: post['slug'])).single.title, post['title']);
  });

  test(
      'movie and show references retain separate destinations and remote poster artwork',
      () async {
    final post = await fixture();
    final films = (post['films'] as List)
        .take(2)
        .map((value) => Map<String, dynamic>.from(value as Map))
        .toList();
    films[1].addAll({
      'mediaKind': 'show',
      'mediaId': 329865,
      'poster': '',
      'posterPath': '/tv-poster.jpg'
    });
    post['films'] = films;
    post['coverFilmIds'] = films.map((film) => film['id']).toList();
    post['mediaCount'] = 12;
    post['hasShows'] = true;
    ApiClient.useClientForTesting(MockClient((_) async => http.Response(
        jsonEncode(post), 200,
        headers: {'content-type': 'application/json; charset=utf-8'})));
    final article =
        (await FlixiePicksCatalog().load(slug: post['slug'])).single;
    expect(article.titleCount, 12);
    expect(article.containsShows, isTrue);
    expect(article.films.first.detailPath, startsWith('/movies/329865'));
    expect(article.films.last.detailPath, startsWith('/shows/329865'));
    expect(article.films.last.homeKey, -329865);
    expect(article.films.last.remotePoster!.resolve(170).url,
        'https://image.tmdb.org/t/p/w185/tv-poster.jpg');
  });
}
