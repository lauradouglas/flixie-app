import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';
import '../../support/library_posters.dart';
import 'package:http/http.dart' as http;
import 'package:flixie_app/features/friendship_films/presentation/widgets/film_ticket.dart';
import '../close_friends/recommendations_journey.dart'
    show SuggestionsFixture, press, sophie, james, alien, severance;

class FilmsFixture extends SuggestionsFixture {
  bool confirmed = false, mine = true, expired = false;
  String status = 'draft';
  List<String>? fields;
  final actions = <String>[];
  final preferences = {'ratings': true, 'picks': true, 'shows': true};
  static const films = [
    alien,
    {'id': 2, 'title': 'Past Lives', 'posterPath': '/fixture-past.jpg'},
    {'id': 3, 'title': 'Arrival', 'posterPath': '/fixture-arrival.jpg'},
    {
      'id': 4,
      'title': 'The Grand Budapest Hotel',
      'posterPath': '/fixture-budapest.jpg'
    }
  ];

  @override
  Future<void> open(WidgetTester t,
      {double scale = 1,
      bool light = false,
      bool pairs = false,
      Widget? page}) async {
    auth.current = auth.current.copyWith(firstName: 'Laura');
    await t.runAsync(warmStartupWordmarks);
    await primeLibraryPosters(t, const {
      'bear': 'welcome/the-bear.jpg',
      'past': 'welcome/past-lives.jpg',
      'arrival': 'assets/editorial/posters/arrival.jpg',
      'budapest': 'welcome/grand-budapest-hotel.jpg'
    });
    await super.open(t, scale: scale, light: light, pairs: pairs, page: page);
  }

  @override
  Future<http.Response> respond(http.Request request) async {
    final path = request.url.path;
    final body = request.body.isEmpty ? {} : jsonDecode(request.body) as Map;
    http.Response reply(Object data, [int code = 200]) =>
        http.Response(jsonEncode(data), code,
            headers: {'content-type': 'application/json; charset=utf-8'});
    if (path.endsWith('/saved-for-us/j/requests/night0')) {
      confirmed = body['decision'] == 'accept';
      return reply(
          {'id': 'night0', 'status': confirmed ? 'accepted' : 'declined'});
    }
    if (!path.contains('/friendship-films')) return super.respond(request);
    if (path.endsWith('/friendship-films')) {
      return reply({
        'friends': [
          {
            'user': sophie,
            'count': 4,
            'incoming': 0,
            if (!mine && status == 'pending') 'review': 2026
          },
          {
            'user': james,
            'count': confirmed ? 1 : 0,
            'incoming': confirmed ? 0 : 1
          }
        ]
      });
    }
    if (path.endsWith('/privacy')) {
      preferences.addAll(body.cast<String, bool>());
      return reply(preferences);
    }
    if (path.endsWith('/recap')) {
      final action = body['action'] as String;
      actions.add(action);
      if (action == 'request') {
        if (body['revision'] != 'rev') return reply({}, 409);
        fields = (body['fields'] as List).cast<String>();
        mine = true;
      } else if (body['id'] != 'v1' || expired) {
        status = 'draft';
        return reply({}, 409);
      }
      status = switch (action) {
        'request' => 'pending',
        'approve' || 'share' => 'approved',
        'decline' => 'declined',
        _ => 'draft'
      };
      return reply({'status': status, 'id': 'v1'});
    }
    final first = path.endsWith('/j');
    final showRatings = !first && preferences['ratings']!;
    final count = first ? (confirmed ? 1 : 0) : 4;
    return reply({
      'friend': first ? james : sophie,
      'preferences': preferences,
      'otherPreferences': {'ratings': !first, 'picks': !first, 'shows': !first},
      'nights': [
        for (final (i, f) in films.take(first ? 1 : 4).indexed)
          {
            'id': 'night$i',
            'movie': f,
            'mine': false,
            'date': '2026-02-${14 + i}',
            'status': count == 0 ? 'pending' : 'accepted',
            if (showRatings) ...{
              'myScore': [9, 9, 10, 5][i],
              'theirScore': [9, 10, 9, 10][i]
            }
          }
      ],
      'picks': [
        if (!first && preferences['picks']!) ...[
          {...films[1], 'mine': true, if (showRatings) 'score': 10},
          {...films[2], 'mine': false, if (showRatings) 'score': 10}
        ]
      ],
      'shows': [
        if (!first && preferences['shows']!) ...[
          {...severance, 'season': 2, 'episode': 5},
          {
            'id': 136315,
            'posterPath': '/fixture-bear.jpg',
            'title': 'The Bear',
            'season': 1,
            'episode': 4
          }
        ]
      ],
      'stats': {
        'close': showRatings ? 3 : 0,
        'rated': showRatings ? 4 : 0,
        if (showRatings) ...{
          'match': 75,
          'split': {'id': 4, 'gap': 5},
          'genre': {
            'name': 'Drama',
            'mean': 9.5,
            'titles': ['Past Lives', 'Arrival']
          }
        }
      },
      'years': [if (count > 0) 2026],
      if (count > 0)
        'recap': {
          'status': status,
          'mine': mine,
          'fields': fields,
          'revision': 'rev',
          if (status != 'draft') 'id': 'v1',
          'template': {
            'year': 2026,
            'count': count,
            'nights': count,
            'names': first ? 'Laura & James' : 'Laura & Sophie',
            'posters': films.take(count).toList(),
            if (showRatings) ...{
              'genre': 'Drama',
              'taste': 75,
              'split': {'title': 'The Grand Budapest Hotel', 'gap': 5}
            },
            if (!first && preferences['picks']!) 'picks': 2
          }
        }
    });
  }
}

Future<void> friendshipJourney(WidgetTester t) async {
  final fixture = FilmsFixture();
  await fixture.open(t);
  Future<void> tap(String label) => press(t, label);
  await tap('Close Friends');
  await tap('Your friendship in films');
  await tap('Sophie');
  await tap('4 films together');
  expect(find.textContaining('Your first film'), findsOneWidget);
  await tap('Alien');
  expect(find.text('Both confirmed'), findsOneWidget);
  expect(find.text('9/10'), findsNWidgets(2));
  await tap('Done');
  await tap('You & Sophie');
  await tap('75% taste match');
  expect(find.textContaining('3 of your 4 films'), findsOneWidget);
  await tap('Biggest disagreement');
  expect(find.text('Your ratings were 5 points apart.'), findsOneWidget);
  await tap('Done');
  await tap('You & Sophie');
  await tap('2 recommendations you loved');
  expect(find.text('You recommended it to Sophie'), findsOneWidget);
  await tap('Severance');
  expect(find.textContaining('Later episodes stay hidden'), findsOneWidget);
  await tap('Done');
  await tap('You & Sophie');
  await tap('See your 2026 recap');
  expect(find.byType(FilmTicket), findsOneWidget);
  expect(find.text('5 points apart'), findsNothing);
  await tap('Choose what to include');
  await tap('First names');
  await tap('Biggest disagreement');
  await tap('Update preview');
  expect(find.text('Laura & Sophie'), findsNothing);
  expect(find.text('5 points apart'), findsOneWidget);
  await tap('Ask Sophie to approve');
  expect(fixture.fields, contains('split'));
  expect(fixture.fields, isNot(contains('names')));
  expect(find.text('Waiting for Sophie'), findsOneWidget);
  expect(find.text('Share recap'), findsNothing);
  await tap('Cancel request');
  expect(fixture.actions, ['request', 'cancel']);
  await tap('You & Sophie');
  await tap('You & Sophie');
  await tap('James');
  expect(find.text('See your 2026 recap'), findsNothing);
  await tap('Alien');
  await tap('Confirm watch');
  expect(fixture.confirmed, isTrue);
  expect(find.text('1 film together'), findsOneWidget);
  expect(find.text('75% taste match'), findsNothing);
  expect(find.text('See your 2026 recap'), findsOneWidget);
}
