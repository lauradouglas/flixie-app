import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Fictional catalogue IDs and read-only responses. No account or real API I/O.
class AdvancedSearchFixture {
  final requests = <http.Request>[];
  bool failCredits = false, failPeople = false;
  late final client = MockClient(handle);

  static const people = [
    {
      'id': 990000001,
      'name': 'Robert Pattinson',
      'known_for_department': 'Acting',
      'media_type': 'person'
    },
    {
      'id': 990000002,
      'name': 'Christopher Nolan',
      'known_for_department': 'Directing',
      'media_type': 'person'
    },
    {
      'id': 990000003,
      'name': 'Casey Runtime',
      'known_for_department': 'Acting',
      'media_type': 'person'
    },
  ];

  static Map<String, dynamic> credit(int id, String title,
          {String type = 'movie', String? job, double popularity = 100}) =>
      {
        'id': id,
        'title': title,
        'type': type,
        'characters': ['Fixture role'],
        'releaseDate': '2026-07-17',
        'voteAverage': 7.0,
        'voteCount': 20,
        'popularity': popularity,
        if (job != null) ...{'job': job, 'department': 'Directing'},
      };

  static Map<String, dynamic> credits(int id) => {
        'allCredits': switch (id) {
          990000001 => [
              credit(1, 'Tenet', popularity: 90),
              credit(2, 'The Odyssey'),
              credit(3, 'Alien', popularity: 80),
              credit(1, 'Local TV collaboration', type: 'tv', popularity: 70),
              credit(42, 'Only this person’s film'),
            ],
          990000003 => [credit(3, 'Alien', popularity: 80)],
          _ => <Map<String, dynamic>>[],
        },
        'crewCredits': id == 990000002
            ? [
                credit(1, 'Tenet', job: 'Director', popularity: 90),
                credit(1, 'Tenet', job: 'Writer', popularity: 90),
                credit(1, 'Tenet', job: 'Director', popularity: 90),
                credit(2, 'The Odyssey', job: 'Director'),
                credit(1, 'Local TV collaboration',
                    type: 'tv', job: 'Producer', popularity: 70),
                credit(42, 'Only this person’s show',
                    type: 'tv', job: 'Director'),
              ]
            : <Map<String, dynamic>>[],
        // A known-for preview must never introduce a match absent from full credits.
        'knownForCredits': [credit(900, 'Preview-only title')],
      };

  http.Response response(Object data, [int status = 200]) =>
      http.Response(jsonEncode(data), status,
          headers: {'content-type': 'application/json'});

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    if (request.method != 'GET') {
      return response({'error': 'Read-only fixture'}, 500);
    }
    if (request.url.path == '/search') {
      if (failPeople) return response({'error': 'Fixture people failure'}, 503);
      final query = (request.url.queryParameters['value'] ?? '').toLowerCase();
      final isPeople = request.url.queryParameters['type'] == 'person';
      final page = int.tryParse(request.url.queryParameters['page'] ?? '') ?? 1;
      return response({
        'page': page,
        'totalPages': query == 'page' ? 2 : 1,
        'totalResults': query == 'page' ? 2 : people.length,
        'results': isPeople
            ? query == 'page'
                ? [people[page == 1 ? 0 : 1]]
                : people
                    .where((p) =>
                        (p['name']! as String).toLowerCase().contains(query))
                    .toList()
            : [
                {'id': 348, 'title': 'Alien', 'media_type': 'movie'}
              ],
      });
    }
    final match =
        RegExp(r'^/people/(\d+)/credits$').firstMatch(request.url.path);
    if (match != null) {
      return failCredits
          ? response({'error': 'Fixture credit failure'}, 503)
          : response(credits(int.parse(match[1]!)));
    }
    return response(
        {'error': 'Unexpected fixture request ${request.url.path}'}, 500);
  }
}
