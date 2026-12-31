import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/movies/presentation/controllers/movie_detail_controller.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watchlist_actions_controller.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/models/movie_friend_activity.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/models/friend_summary.dart';
import 'package:flixie_app/models/friend_recommendation.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/movie_list.dart';
import 'package:flixie_app/models/movie_friend_list_entry.dart';
import 'package:flixie_app/models/watch_provider.dart';
import '../../movie_detail_loading_test.dart' show DelayedMovies;
import 'show_detail_controller_test.dart' show ShowAuth, flush;

class FriendsMovies extends DelayedMovies {
  int activityReads = 0, summaryReads = 0, unusedReads = 0;
  @override
  Future<MovieFriendDetails> getMovieFriendDetails(
      int id, String userId) async {
    activityReads++;
    return (
      activities: const <MovieFriendActivity>[],
      reviewCount: null,
      legacy: true
    );
  }

  @override
  Future<FriendSummaryResponse> getFriendSummary(int id) async {
    summaryReads++;
    return const FriendSummaryResponse(
        reviewCount: 7,
        friendCount: 0,
        watchedCount: 0,
        favouriteCount: 0,
        watchlistCount: 0);
  }

  @override
  Future<FriendRecommendationResponse> getFriendRecommendation(int id) async {
    unusedReads++;
    throw StateError('Unused recommendation must not be fetched');
  }

  @override
  Future<({int? rating, bool? recommended})> getUserMovieRating(
          int id, String viewer) async =>
      (rating: null, recommended: null);
}

class DetailActions extends WatchlistActionsController {
  @override
  Future<List<MovieWatchEntry>> getMovieWatchHistory(
          String viewer, int id) async =>
      [];
  @override
  Future<List<MovieList>> getMyListsContainingMovie(
          String viewer, int id) async =>
      [];
  @override
  Future<List<MovieFriendListEntry>> getFriendsListsContainingMovie(
          String viewer, int id) async =>
      [];
  @override
  Future<List<WatchProvider>> getUserWatchProviders(String viewer) async => [];
}

class SlowFriendLists extends DetailActions {
  final friends = Completer<List<MovieFriendListEntry>>();
  @override
  Future<List<MovieList>> getMyListsContainingMovie(
          String viewer, int id) async =>
      [const MovieList(id: 'mine', name: 'Horror', removed: false)];
  @override
  Future<List<MovieFriendListEntry>> getFriendsListsContainingMovie(
          String viewer, int id) =>
      friends.future;
}

void main() {
  test('personal list membership is usable even when friend lists lag or fail',
      () async {
    final auth = ShowAuth();
    final actions = SlowFriendLists();
    final service = FriendsMovies()..providers.complete([]);
    final controller =
        MovieDetailController(auth: auth, service: service, actions: actions);
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);
    final load = controller.load('348');
    service.core[348]!.complete(const Movie(id: 348, title: 'Alien'));
    await flush();
    expect(controller.listsContainingMovieLoading, isFalse);
    expect(controller.myListsContainingMovie.single.name, 'Horror');
    expect(controller.sectionStates['friend lists'], 'loading');
    actions.friends.completeError(StateError('Friends unavailable'));
    await load;
    expect(controller.sectionStates['friend lists'], 'error');
    expect(controller.sectionStates['lists'], isNull);
    expect(controller.myListsContainingMovie.single.name, 'Horror');
  });

  test(
      'legacy friends start with core and load the displayed count once before Overview',
      () async {
    final auth = ShowAuth();
    final service = FriendsMovies();
    service.providers.complete([]);
    service.reviews.complete([]);
    final controller = MovieDetailController(
        auth: auth, service: service, actions: DetailActions());
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);
    final load = controller.load('348');
    await flush();
    expect(service.activityReads, 1);
    expect(service.summaryReads, 1);
    expect(service.unusedReads, 0);
    expect(service.reviewCalls, 0);
    expect(service.imageCalls, 0);
    service.core[348]!.complete(const Movie(id: 348, title: 'Alien'));
    await load;
    expect(controller.movie!.title, 'Alien');
    expect(controller.reviewCount, 7);
    expect(controller.needsReviewFallback, isFalse);
    expect(service.reviewCalls, 0);
    await Future.wait([controller.ensureReviews(), controller.ensureReviews()]);
    expect(service.reviewCalls, 1);
    expect(controller.reviewCount, 0);
    expect(service.imageCalls, 0);
    await Future.wait(
        [controller.ensureOverview(), controller.ensureOverview()]);
    expect(service.imageCalls, 1);
    expect(service.unusedReads, 0);
    expect(controller.friendSummaryLoading, false);
  });
}
