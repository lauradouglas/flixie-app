import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/features/authentication/data/setup_service.dart';
import 'support/api_fixture.dart';

void main() {
  test(
      'explicit film and show favourites use their own APIs without changing sharing',
      () async {
    final calls = <String>[];
    useApiFixture(MockClient((request) async {
      calls.add('${request.method} ${request.url.path}');
      if (request.url.path.endsWith('/movies/favorites')) {
        expect(jsonDecode(request.body), {
          'movieIds': [348]
        });
        return http.Response(
            jsonEncode([
              {'movieId': 348}
            ]),
            200);
      }
      expect(request.url.path, '/users/fictional-signup/shows/favorites');
      expect(jsonDecode(request.body), {
        'showIds': [1396]
      });
      return http.Response(
          jsonEncode([
            {'showId': 1396}
          ]),
          200);
    }));
    const service = SetupService();
    await service.addProfileFavourite(
        'fictional-signup', const SetupTitle(348, 'Alien', null));
    await service.addProfileFavourite('fictional-signup',
        const SetupTitle(1396, 'Breaking Bad', null, isShow: true));
    expect(calls, [
      'POST /users/fictional-signup/movies/favorites',
      'POST /users/fictional-signup/shows/favorites'
    ]);
  });
}
