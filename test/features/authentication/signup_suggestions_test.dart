import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/home/data/trending_service.dart';
import 'package:flixie_app/features/authentication/data/signup_journey_service.dart';

void main() {
  setUp(() => TrendingService.clearSessionCacheForTesting());
  tearDown(() => ApiClient.useClientForTesting(null));
  Map<String, Object> movie(int id, String name) =>
      {'id': id, 'name': name, 'poster': '/fixture.jpg'};
  test(
      'one grid orders trending then classics then highly rated, removes overlaps and keeps movie/show identity',
      () async {
    ApiClient.useClientForTesting(MockClient((request) async {
      if (request.url.path.contains('/trending/')) {
        return http.Response(
            jsonEncode([
              {...movie(348, 'Alien'), 'mediaType': 'MOVIE'},
              {...movie(348, 'Fictional show'), 'mediaType': 'SHOW'},
            ]),
            200);
      }
      expect(request.url.path, endsWith('/movies/signup-suggestions'));
      return http.Response(
          jsonEncode({
            'classics': [
              movie(348, 'Alien'),
              movie(238, 'The Godfather'),
              movie(238, 'The Godfather')
            ],
            'highlyRated': [
              movie(238, 'The Godfather'),
              movie(557, 'Spider-Man')
            ],
          }),
          200);
    }));
    final rows = await const SignupJourneyService().initialSuggestions();
    expect(rows.map((row) => row.key),
        ['movie:348', 'show:348', 'movie:238', 'movie:557']);
    expect(rows.map((row) => row.reason),
        ['Trending now', 'Trending now', 'Classic', 'Highly rated']);
  });
  test(
      'each source supplies six unique titles without duplicate slots consuming the quota',
      () async {
    ApiClient.useClientForTesting(MockClient((request) async => http.Response(
        jsonEncode(request.url.path.contains('/trending/')
            ? List.generate(12,
                (i) => {...movie(i + 1, 'Trending $i'), 'mediaType': 'MOVIE'})
            : {
                'classics': [
                  movie(1, 'Overlap'),
                  ...List.generate(12, (i) => movie(i + 20, 'Classic $i'))
                ],
                'highlyRated': [
                  movie(20, 'Overlap'),
                  ...List.generate(12, (i) => movie(i + 40, 'Rated $i'))
                ],
              }),
        200)));
    final rows = await const SignupJourneyService().initialSuggestions();
    expect(rows, hasLength(18));
    expect(rows.take(6).every((row) => row.reason == 'Trending now'), isTrue);
    expect(
        rows.skip(6).take(6).every((row) => row.reason == 'Classic'), isTrue);
    expect(rows.skip(12).every((row) => row.reason == 'Highly rated'), isTrue);
    expect(rows.map((row) => row.key).toSet(), hasLength(18));
  });
  for (final failed in ['trending', 'established', 'both']) {
    test('source failure $failed preserves useful results or exposes retry',
        () async {
      ApiClient.useClientForTesting(MockClient((request) async {
        final trending = request.url.path.contains('/trending/');
        if (failed == 'both' ||
            (trending && failed == 'trending') ||
            (!trending && failed == 'established')) {
          return http.Response('{}', 503);
        }
        return http.Response(
            jsonEncode(trending
                ? [
                    {...movie(348, 'Alien'), 'mediaType': 'MOVIE'}
                  ]
                : {
                    'classics': [movie(238, 'The Godfather')],
                    'highlyRated': [movie(557, 'Spider-Man')]
                  }),
            200);
      }));
      final request = const SignupJourneyService().initialSuggestions();
      if (failed == 'both') {
        await expectLater(request, throwsA(isA<Exception>()));
      } else {
        final rows = await request;
        expect(rows.map((row) => row.name),
            failed == 'trending' ? ['The Godfather', 'Spider-Man'] : ['Alien']);
      }
    });
  }
}
