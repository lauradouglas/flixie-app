import 'dart:async';
import 'dart:convert';

import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/data/show_detail_service.dart';
import 'package:flixie_app/features/movies/presentation/controllers/movie_detail_controller.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watchlist_actions_controller.dart';
import 'package:flixie_app/models/friend_summary.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/models/movie_list.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../movie_detail_loading_test.dart' show DelayedMovies;
import '../../../support/api_fixture.dart';
import '../show_detail_controller_test.dart' show ShowAuth;

class _Movies extends DelayedMovies {
  @override
  Future<FriendSummaryResponse> getFriendSummary(int id) async =>
      const FriendSummaryResponse(
          reviewCount: 0,
          friendCount: 1,
          watchedCount: 1,
          favouriteCount: 0,
          watchlistCount: 0);

  @override
  Future<({int? rating, bool? recommended})> getUserMovieRating(
          int id, String viewer) async =>
      (rating: null, recommended: null);
}

class _Actions extends WatchlistActionsController {
  @override
  Future<List<MovieWatchEntry>> getMovieWatchHistory(
          String userId, int movieId) async =>
      [];
  @override
  Future<List<WatchProvider>> getUserWatchProviders(String userId) async => [];
}

const preview = {
  'id': 'shared',
  'name': 'Alien',
  'userId': 'other',
  'visibility': 'FRIENDS',
  'isOwner': false,
  'canEdit': true,
  'itemCount': 100,
  'movieCount': 91,
  'showCount': 9,
  'previewPosterUrls': ['/alien.jpg']
};

void main() {
  test(
      'opening a film shares the friends response and reads only matching list previews',
      () async {
    final paths = <String>[];
    useApiFixture(MockClient((request) async {
      final path = request.url.path;
      paths.add(path.split('/').last);
      if (path.endsWith('/friends-activity')) {
        return http.Response(
            jsonEncode([
              {
                'user': {
                  'id': 'friend',
                  'username': 'Ripley',
                  'profileBadges': [
                    {'badge': 'FOUNDER'}
                  ]
                },
                'watched': true
              },
              {
                'user': {
                  'id': 'other',
                  'username': 'Dallas',
                  'profileBadges': [
                    {'badge': 'FOUNDER'}
                  ]
                },
                'list': preview
              },
            ]),
            200);
      }
      if (path.endsWith('/lists/containing/movie/348')) {
        return http.Response(
            jsonEncode({
              'listIds': ['shared'],
              if (request.url.queryParameters['includePreviews'] == 'true')
                'lists': [preview],
            }),
            200);
      }
      if (path.endsWith('/lists')) {
        return http.Response(jsonEncode([preview]), 200);
      }
      throw StateError('Unexpected request: $path');
    }));
    final auth = ShowAuth();
    final service = _Movies()..providers.complete([]);
    final controller = MovieDetailController(
        auth: auth, service: service, actions: _Actions());
    addTearDown(auth.dispose);
    addTearDown(controller.dispose);
    final load = controller.load('348');
    service.core[348]!.complete(const Movie(id: 348, title: 'Alien'));
    await load;
    expect(controller.friendsActivity.single.username, 'Ripley');
    expect(controller.friendsActivity.single.profileBadges, ['FOUNDER']);
    expect(controller.friendsListsContainingMovie.single.friendName, 'Dallas');
    expect(controller.friendsListsContainingMovie.single.movieCount, 91);
    expect(controller.friendsListsContainingMovie.single.profileBadges,
        ['FOUNDER']);
    expect(controller.myListsContainingMovie.single.itemCount, 100);
    expect(controller.myListsContainingMovie.single.isOwner, false);
    expect(paths, unorderedEquals(['friends-activity', '348']));
    paths.clear();
    await controller.refresh('348');
    expect(paths, unorderedEquals(['friends-activity', '348']));
  });

  test(
      'show detail uses its matching preview and the picker keeps its own metadata',
      () async {
    final queries = <Map<String, String>>[];
    useApiFixture(MockClient((request) async {
      expect(request.url.path, endsWith('/lists/containing/show/348'));
      queries.add(request.url.queryParameters);
      return http.Response(
          jsonEncode({
            'listIds': ['shared'],
            'lists': [
              preview,
              {...preview, 'id': 'unrelated'}
            ],
          }),
          200);
    }));
    final lists =
        await const ShowDetailService().containingLists('viewer', 348);
    expect(lists.single.id, 'shared');
    expect(lists.single.previewPosterUrls, ['/alien.jpg']);
    expect(lists.single.showCount, 9);
    const picker =
        MovieList(id: 'shared', name: 'Local', removed: false, canEdit: false);
    expect(
        await UserService.getMyListsContainingMedia('viewer', 348,
            isShow: true, lists: [picker]),
        [picker]);
    expect(queries, [
      {'includePreviews': 'true'},
      isEmpty
    ]);
  });

  test('incomplete previews do not silently clear list membership', () async {
    useApiFixture(MockClient((_) async => http.Response(
        jsonEncode({
          'listIds': ['shared'],
          'lists': [
            {'id': 'unrelated'}
          ]
        }),
        200)));
    await expectLater(UserService.getMyListsContainingMovie('viewer', 348),
        throwsFormatException);
  });

  test('sharing a pending read respects viewer, refresh and retry boundaries',
      () async {
    final requests = <Completer<http.Response>>[];
    useApiFixture(MockClient((_) {
      requests.add(Completer<http.Response>());
      return requests.last.future;
    }));
    final service = MovieService();
    final failed = Future.wait<Object>([
      service.getFriendsMovieActivity(348, 'viewer'),
      UserService.getFriendsListsContainingMovie('viewer', 348),
    ]);
    final error = expectLater(failed, throwsException);
    final second = service.getFriendsMovieActivity(348, 'another');
    service.evictMovie(348);
    final fresh = UserService.getFriendsListsContainingMovie('viewer', 348);
    await Future<void>.delayed(Duration.zero);
    expect(requests, hasLength(3));
    requests[0].complete(http.Response('{}', 403));
    requests[1].complete(http.Response('[]', 200));
    requests[2].complete(http.Response('[]', 200));
    await error;
    expect(await second, isEmpty);
    expect(await fresh, isEmpty);
    final retry = service.getFriendsMovieActivity(348, 'viewer');
    await Future<void>.delayed(Duration.zero);
    expect(requests, hasLength(4));
    requests.last.complete(http.Response('[]', 200));
    expect(await retry, isEmpty);
  });
}
