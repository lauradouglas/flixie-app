import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watched_movie.dart';
import 'pick_navigation_fixture.dart';

Map<String, dynamic> historyFilm(int id, String title, String viewer) => {
      'id': 'watched-$id',
      'userId': viewer,
      'movieId': id,
      'watchedAt': '2026-12-18T18:00:00Z',
      'rating': 9,
      'movie': {'id': id, 'title': title, 'releaseDate': '1979-05-25'},
    };

class HistoryNavigationAuth extends NavigationAuth {
  bool showUnratedExample = false;

  Map<String, dynamic> get unratedExample => {
        ...historyFilm(77, 'Memento', viewer),
        'watchedAt': null,
        'rating': null,
        'movie': {'id': 77, 'title': 'Memento', 'releaseDate': '2000-10-11'},
      };

  @override
  User get dbUser => super.dbUser.copyWith(profileBadges: [
        'EARLY_ADOPTER'
      ], watchedMovies: [
        for (final (id, title) in [(348, 'Alien'), (157336, 'Interstellar')])
          WatchedMovie.fromJson(historyFilm(id, title, viewer)),
        if (showUnratedExample) WatchedMovie.fromJson(unratedExample),
      ], watchedShows: [
        {
          'showId': 157239,
          'show': {'id': 157239, 'title': 'Alien: Earth'}
        }
      ]);
}

/// Fictional data on the actual app router. No network or real account writes.
class WatchHistoryNavigationFixture extends PickNavigationFixture {
  WatchHistoryNavigationFixture({bool showUnratedExample = false}) {
    auth.showUnratedExample = showUnratedExample;
  }

  @override
  Future<void> install() async {
    SharedPreferences.setMockInitialValues({});
    await super.install();
  }

  final _historyAuth = HistoryNavigationAuth();
  @override
  HistoryNavigationAuth get auth => _historyAuth;
  final historyRequests = <http.Request>[];
  bool failHistory = false;
  bool includeObsession = false;
  Completer<http.Response>? heldHistory;
  @override
  http.Client get client => _historyClient;
  late final http.Client _historyClient = MockClient((request) async {
    historyRequests.add(request);
    final path = request.url.path;
    Object? data;
    if (request.method == 'POST' && path.endsWith('/user/rating')) {
      data = null;
    } else if (path.endsWith('/friend-recommendations')) {
      data = {'items': []};
    } else if (path.endsWith('/movies/watched')) {
      if (heldHistory != null) return heldHistory!.future;
      if (failHistory) return http.Response('{}', 503);
      data = auth.viewer == 'viewer'
          ? [
              historyFilm(348, 'Alien', auth.viewer),
              historyFilm(157336, 'Interstellar', auth.viewer),
              if (auth.showUnratedExample) auth.unratedExample,
              if (includeObsession) historyFilm(999, 'Obsession', auth.viewer),
            ]
          : [historyFilm(557, 'Spider-Man', auth.viewer)];
    } else if (path.endsWith('/movies/reviews')) {
      data = [];
    } else if (path.contains('/movie/') && path.endsWith('/reflections')) {
      data = {'items': []};
    } else if (path.contains('/movie/') && path.endsWith('/watches')) {
      final ids = path.endsWith('/movie/watches')
          ? (auth.viewer == 'viewer'
              ? [
                  348,
                  157336,
                  if (auth.showUnratedExample) 77,
                  if (includeObsession) 999
                ]
              : [557])
          : [int.parse(path.split('/')[4])];
      data = [
        for (final id in ids) ...[
          {
            'id': 'watch-$id',
            'userId': auth.viewer,
            'movieId': id,
            'watchedAt': id == 77 ? null : '2026-12-18T18:00:00Z',
            'rating': id == 77 ? null : 9,
            'watchedAtCinema': true,
            'companions': [],
          },
          if (id == 348)
            {
              'id': 'watch-alien-previous',
              'userId': auth.viewer,
              'movieId': id,
              'watchedAt': '2025-10-31T18:00:00Z',
              'rating': 8.5,
            },
        ]
      ];
    } else if (path.endsWith('/shows/watched')) {
      data = [
        {
          'showId': 157239,
          'createdAt': '2026-12-12T18:00:00Z',
          'show': {'id': 157239, 'title': 'Alien: Earth'},
        }
      ];
    } else {
      if (request.method != 'GET') {
        throw StateError('Unexpected fixture write: ${request.method} $path');
      }
      return super.client.get(request.url, headers: request.headers);
    }
    return http.Response(jsonEncode(data), 200,
        headers: {'content-type': 'application/json'});
  });

  @override
  void dispose() {
    super.client.close();
    super.dispose();
  }
}
