import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/models/country.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/authentication/data/setup_service.dart';
import '../../support/api_fixture.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
      'setup keeps services with absent regional flags and ranks familiar brands first',
      () {
    WatchProvider provider(String name, int priority) =>
        WatchProvider.fromJson({
          'id': priority + 1,
          'providerName': name,
          'displayPriority': priority,
        });
    final catalogue = [
      provider('MUBI', 0),
      provider('NOW TV Cinema', 1),
      provider('Amazon Prime Video', 2),
      provider('HBO Max', 3),
      provider('Disney Plus', 4),
      provider('Netflix', 5),
      provider('Apple TV', 6),
    ];
    expect(setupProviders(catalogue).map((p) => p.providerName), [
      'Apple TV',
      'Netflix',
      'Disney Plus',
      'HBO Max',
      'Amazon Prime Video',
      'NOW TV Cinema',
      'MUBI',
    ]);
    expect(setupProviders(catalogue, query: ' NETFLIX ').single.providerName,
        'Netflix');
  });

  test('movie suggestions mix current hits and classics without duplicates',
      () {
    MovieShort movie(int id) => MovieShort(id: id, name: 'Movie $id');
    final mixed = blendSetupMovies([movie(1), movie(2), movie(3)],
        [movie(4), movie(1), movie(5), movie(6)]);
    expect(mixed.map((m) => m.id), [1, 4, 2, 3, 5, 6]);
    expect(blendSetupMovies([], [movie(4)]).single.id, 4);
    expect(blendSetupMovies([movie(1)], []).single.id, 1);
  });

  test('setup adds movies and shows using user watchlist routes', () async {
    final requests = <String>[];
    useApiFixture(MockClient((request) async {
      requests.add('${request.method} ${request.url.path}');
      return http.Response('{}', 200,
          headers: {'content-type': 'application/json'});
    }));
    const service = SetupService();
    await service.addToWatchlist('viewer', const SetupTitle(77, 'Film', null));
    await service.addToWatchlist(
        'viewer', const SetupTitle(88, 'Show', null, isShow: true));
    await MovieService().removeFromWatchlist('viewer', 77);
    expect(requests, [
      'POST /users/viewer/movie/watchlist/77',
      'POST /users/viewer/show/watchlist/88',
      'DELETE /users/viewer/movie/watchlist/77',
    ]);
  });

  test(
      'setup uses the TV search contract and persists country with service IDs',
      () async {
    final requests = <http.Request>[];
    useApiFixture(MockClient((request) async {
      requests.add(request);
      return http.Response(
          jsonEncode(request.url.path.endsWith('/search')
              ? {
                  'results': [
                    {'id': 77, 'name': 'A show', 'media_type': 'tv'}
                  ]
                }
              : {'id': 'viewer', 'username': 'Viewer', 'email': ''}),
          200,
          headers: {'content-type': 'application/json'});
    }));
    const service = SetupService();
    final result = await service.search('show', true);
    expect(requests.single.url.queryParameters['type'], 'tv');
    expect(result.single.isShow, isTrue);
    await service.saveWatching(
        'viewer',
        const Country(id: 1, abbreviation: 'GB', name: 'UK', nativeName: 'UK'),
        {8});
    expect(jsonDecode(requests[1].body), {'countryId': 1});
    expect(jsonDecode(requests[2].body), {
      'watchProviderIds': [8]
    });
    expect(requests[2].method, 'PUT');
  });
}
