import 'dart:async';
import 'dart:convert';

import 'package:flixie_app/features/movies/presentation/controllers/movie_detail_controller.dart';
import 'package:flixie_app/features/movies/presentation/widgets/review_count_label.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/models/movie_friend_list_entry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../movie_detail_loading_test.dart' show DelayedMovies;
import '../../support/api_fixture.dart';
import 'movie_detail_request_priority_test.dart' show DetailActions;
import 'show_detail_controller_test.dart' show ShowAuth, flush;

class _Movies extends DelayedMovies {
  @override
  Future<({int? rating, bool? recommended})> getUserMovieRating(
          int id, String viewer) async =>
      (rating: null, recommended: null);
}

class _Actions extends DetailActions {
  @override
  Future<List<MovieFriendListEntry>> getFriendsListsContainingMovie(
          String viewer, int id) =>
      UserService.getFriendsListsContainingMovie(viewer, id);
}

const _person = {
  'id': 'ripley',
  'username': 'Ripley',
  'profileBadges': [
    {'badge': 'EARLY_ADOPTER'}
  ],
};
const _rows = [
  {'user': _person, 'watched': true, 'watchCount': 3, 'rating': 9},
  {
    'user': _person,
    'list': {
      'id': 'weekend',
      'name': 'Weekend',
      'movieCount': 24,
      'previewPosterUrls': ['/alien.jpg']
    }
  },
];

http.Response _json(Object value) => http.Response(jsonEncode(value), 200);

({ShowAuth auth, MovieDetailController data, _Movies service}) _fixture() {
  final auth = ShowAuth();
  final service = _Movies()
    ..providers.complete([])
    ..reviews.complete([]);
  final data =
      MovieDetailController(auth: auth, service: service, actions: _Actions());
  addTearDown(auth.dispose);
  addTearDown(data.dispose);
  return (auth: auth, data: data, service: service);
}

void main() {
  const activity = '/movies/id/348/friends-activity';
  const summary = '/movies/348/friend-summary';
  const film = Movie(id: 348, title: 'Alien');

  test(
      'opening and refreshing a film share one read across activity, list previews and the count',
      () async {
    final requests = <Uri>[];
    useApiFixture(MockClient((request) async {
      requests.add(request.url);
      return _json(
          {'items': _rows, 'reviewCount': requests.length == 1 ? 47 : 0});
    }));
    final (:auth, :data, :service) = _fixture();
    final load = data.load('348');
    await flush();
    expect(requests.single.path, activity);
    expect(requests.single.queryParameters,
        {'userId': auth.dbUser!.id, 'view': 'detail'});
    service.core[348]!.complete(film);
    await load;
    expect(data.friendsActivity.single.watchCount, 3);
    expect(data.friendsActivity.single.profileBadges, ['EARLY_ADOPTER']);
    expect(data.friendsListsContainingMovie.single.movieCount, 24);
    expect(data.friendsListsContainingMovie.single.profileBadges,
        ['EARLY_ADOPTER']);
    expect(data.reviewCount, 47);
    expect(data.needsReviewFallback, isFalse);
    await data.refresh('348');
    expect(requests.map((url) => url.path), [activity, activity]);
    expect(data.reviewCount, 0);
    expect(data.needsReviewFallback, isFalse);
    expect(service.reviewCalls, 0);
  });

  test(
      'an old server returns an array and the independent summary supplies its total',
      () async {
    final reads = <String>[];
    final pending = Completer<http.Response>();
    useApiFixture(MockClient((request) async {
      reads.add(request.url.path);
      if (request.url.path == activity) return _json(_rows);
      expect(request.url.queryParameters['includeReviewCount'], 'true');
      return pending.future;
    }));
    final fixture = _fixture();
    final load = fixture.data.load('348');
    fixture.service.core[348]!.complete(film);
    await flush();
    expect(reads, [activity, summary]);
    expect(fixture.data.friendsActivity.single.username, 'Ripley');
    expect(fixture.data.needsReviewFallback, isFalse);
    pending.complete(_json({
      'friendCount': 1,
      'watchlistCount': 0,
      'favouriteCount': 0,
      'watchedCount': 1,
      'reviewCount': 8
    }));
    await load;
    expect(fixture.data.reviewCount, 8);
    expect(fixture.service.reviewCalls, 0);
  });

  testWidgets(
      'missing detail count keeps friends and loads reviews only when the badge appears',
      (tester) async {
    final reads = <String>[];
    useApiFixture(MockClient((request) async {
      reads.add(request.url.path);
      return _json({'items': _rows});
    }));
    final fixture = _fixture();
    final data = fixture.data;
    final load = data.load('348');
    fixture.service.core[348]!.complete(film);
    await load;
    expect(data.reviewCount, isNull);
    expect(data.needsReviewFallback, isTrue);
    expect(data.friendsActivity.single.username, 'Ripley');
    expect(fixture.service.reviewCalls, 0);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ListenableBuilder(
      listenable: data,
      builder: (_, __) => ReviewCountLabel(
          count: data.reviewCount,
          onVisible: data.needsReviewFallback ? data.ensureReviews : null),
    ))));
    await tester.pumpAndSettle();
    expect(fixture.service.reviewCalls, 1);
    expect(find.text('0'), findsOneWidget);
    expect(reads, [activity]);
    await tester.pumpWidget(const SizedBox());
  });

  test('a late array cannot trigger a summary lookup on a different account',
      () async {
    final reads = <String>[];
    final pending = Completer<http.Response>();
    useApiFixture(MockClient((request) async {
      reads.add(request.url.path);
      return pending.future;
    }));
    final (:auth, :data, :service) = _fixture();
    final load = data.load('348');
    service.core[348]!.complete(film);
    await flush();
    auth.select('someone-else');
    pending.complete(_json(_rows));
    await load;
    expect(reads, [activity]);
    expect(data.friendsActivity, isEmpty);
    expect(data.friendsListsContainingMovie, isEmpty);
    expect(data.reviewCount, isNull);
  });

  test('failed activity has an independent retry and no legacy request',
      () async {
    final reads = <String>[];
    useApiFixture(MockClient((request) async {
      reads.add(request.url.path);
      if (reads.length == 1) return http.Response('{"message":"Denied"}', 403);
      return _json({'items': _rows, 'reviewCount': 4});
    }));
    final fixture = _fixture();
    final load = fixture.data.load('348');
    fixture.service.core[348]!.complete(film);
    await load;
    expect(fixture.data.movie!.title, 'Alien');
    expect(fixture.data.sectionStates['activity'], 'error');
    expect(reads, [activity]);
    await fixture.data.sectionRetries['activity']!();
    expect(fixture.data.reviewCount, 4);
    expect(fixture.data.friendsActivity.single.rating, 9);
    expect(reads, [activity, activity]);
  });
}
