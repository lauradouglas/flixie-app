import 'package:flixie_app/features/recommendations/models/endorsement_changes.dart';
import 'package:flixie_app/features/recommendations/models/friend_endorsement.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/home/data/home_data_service.dart';
import 'package:flixie_app/features/home/data/trending_service.dart';
import 'package:flixie_app/features/home/presentation/controllers/home_controller.dart';
import 'package:flixie_app/features/home/presentation/controllers/home_watch_plans_controller.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'package:flixie_app/models/friend_media_interaction.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flixie_app/models/user.dart';

const alien = MovieShort(id: 13, name: 'Alien');
const odyssey = MovieShort(id: 14, name: 'The Odyssey');
User viewer(String id) => User(
    id: id,
    username: id,
    email: '$id@example.invalid',
    iconColorId: 0,
    completedSetup: true,
    darkMode: true);
Future<void> flush() => Future<void>.delayed(Duration.zero);

class SessionAuth extends ChangeNotifier implements AuthProvider {
  User? user = viewer('first');
  @override
  List<MovieShort>? cachedTrending;
  int profiles = 0;
  Completer<void>? profileGate;
  @override
  Future<bool> ensureLibraryLoaded() async {
    libraryReads++;
    return libraryRequest == null ? true : await libraryRequest!();
  }

  int libraryReads = 0;
  Future<bool> Function()? libraryRequest;
  @override
  User? get dbUser => user;
  @override
  int activityVersion = 0;
  @override
  bool activityIncludesRefreshedProfile = false;
  void select(User? value) {
    user = value;
    notifyListeners();
  }

  @override
  void markActivityChanged() => activity();
  void activity({bool refreshed = false}) {
    activityIncludesRefreshedProfile = refreshed;
    activityVersion++;
    notifyListeners();
  }

  @override
  Future<void> refreshUserData() async {
    profiles++;
    if (profileGate != null) await profileGate!.future;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class Plans extends HomeWatchPlansController {
  Plans(super.cache);
  final loads = <bool>[];
  Future<void> Function()? request;
  @override
  Future<void> load(User? user, {bool force = true}) async {
    loads.add(force);
    await request?.call();
  }
}

class Data extends HomeDataService {
  final calls = <String>[];
  Future<MovieWatchEntry?> Function(String)? diaryRequest;
  @override
  Future<MovieWatchEntry?> latestDiaryEntry(String id) {
    calls.add('diary:$id');
    return diaryRequest?.call(id) ?? Future.value();
  }

  Future<List<MovieShort>> Function(bool)? trendingRequest;
  Future<List<MovieShort>> Function(String, bool)? recommendationRequest;
  Future<List<FriendMediaInteraction>> Function(String, int)? friendRequest;
  bool detailsPending = false;
  final details = Completer<List<MovieShort>>();
  @override
  Future<HomeTrendingPage> trending(String scope,
      {bool refresh = false}) async {
    calls.add('trending:$refresh');
    final movies =
        await (trendingRequest?.call(refresh) ?? Future.value([alien]));
    return (movies: movies, detailsPending: detailsPending);
  }

  @override
  Future<List<MovieShort>> trendingDetails(String scope) => details.future;

  @override
  Future<List<MovieShort>> recommendations(String id, {bool refresh = false}) {
    calls.add('recommendations:$id:$refresh');
    return recommendationRequest?.call(id, refresh) ?? Future.value([odyssey]);
  }

  @override
  Future<List<ContinueWatchingShow>> continueWatching(String id,
      {int limit = 10}) async {
    expect(limit, 10);
    calls.add('continue:$id');
    return [];
  }

  Set<int> savedIds = {};
  @override
  Future<Set<int>> watchlist(String id, {HomePreview? onPreview}) async {
    calls.add('watchlist:$id');
    return {...savedIds};
  }

  @override
  Future<List<FriendMediaInteraction>> showFriends(String id, int showId) {
    calls.add('show-friends:$id:$showId');
    return Future.value(const [
      FriendMediaInteraction(
          userId: 'fictional',
          username: 'Robin',
          onWatchlist: true,
          favourited: true,
          profileBadges: ['fixture-border'])
    ]);
  }

  @override
  Future<List<FriendMediaInteraction>> friends(String id, int movieId) {
    calls.add('friends:$id:$movieId');
    return friendRequest?.call(id, movieId) ?? Future.value([]);
  }
}

void main() {
  late SessionAuth auth;
  late Data data;
  late WatchRequestCache cache;
  late Plans plans;
  late HomeController home;
  setUp(() {
    HomeController.clearSessionSnapshotForTesting();
    auth = SessionAuth();
    data = Data();
    cache = WatchRequestCache();
    plans = Plans(cache);
    home = HomeController(auth: auth, watchPlans: plans, service: data);
  });
  tearDown(() {
    home.dispose();
    auth.dispose();
    cache.dispose();
  });

  test('hiding and restoring a show keeps a film with the same ID intact', () {
    const show = MovieShort(id: 13, name: 'Attack on Titan', mediaType: 'show');
    home.recommendations.update(data: const [alien, show]);
    home.removeRecommendation(show.homeKey);
    expect(home.recommendations.value.data, [alien]);
    home.restoreRecommendation(show, 1);
    expect(home.recommendations.value.data, [alien, show]);
    home.removeRecommendation(alien.homeKey);
    expect(home.recommendations.value.data, [show]);
    home.restoreRecommendation(alien, 0);
    expect(home.recommendations.value.data, [alien, show]);
  });

  test(
      'latest diary clears after deletion and ignores another account’s pending response',
      () async {
    const entry = MovieWatchEntry(
        id: 'saved-entry',
        userId: 'first',
        movieId: 348,
        removed: false,
        watchedAt: '2020-04-03',
        createdAt: '2026-11-11');
    data.diaryRequest = (_) async => entry;
    home.start();
    await flush();
    await flush();
    expect(home.latestDiary.value.data?.id, 'saved-entry');
    data.diaryRequest = (_) async => null;
    auth.activity();
    await flush();
    await flush();
    expect(home.latestDiary.value.data, isNull);
    final pending = Completer<MovieWatchEntry?>();
    data.diaryRequest =
        (id) => id == 'first' ? pending.future : Future.value(null);
    auth.activity();
    await flush();
    auth.select(viewer('second'));
    await flush();
    await flush();
    pending.complete(entry);
    await flush();
    await flush();
    expect(home.latestDiary.value.data, isNull);
    expect(home.userId, 'second');
  });

  test(
      'friendship removal clears context immediately and rejects a pending endorsed refresh',
      () async {
    const endorsed = MovieShort(
        id: 348,
        name: 'Alien',
        socialBoost: .02,
        friendEndorsements: [
          FriendEndorsement(
              userId: 'casey', username: 'Casey', action: 'recommendation')
        ]);
    data.recommendationRequest = (_, __) async => [endorsed];
    home.start();
    await flush();
    await flush();
    expect(
        home.recommendations.value.data.single.friendEndorsements, isNotEmpty);
    final old = Completer<List<MovieShort>>();
    final replacement = Completer<List<MovieShort>>();
    var calls = 0;
    data.recommendationRequest =
        (_, __) => ++calls == 1 ? old.future : replacement.future;
    final previous = home.refreshRecommendations();
    EndorsementChanges.instance.friendshipChanged('first');
    expect(home.recommendations.value.data.single.friendEndorsements, isEmpty);
    old.complete([endorsed]);
    await previous;
    expect(home.recommendations.value.data.single.friendEndorsements, isEmpty);
    replacement.complete([alien]);
    await flush();
    expect(home.recommendations.value.data, [alien]);
    expect(calls, 2);
  });

  test(
      'Home remount cannot reuse endorsed snapshot while revalidation is pending',
      () async {
    const endorsed = MovieShort(id: 348, name: 'Alien', friendEndorsements: [
      FriendEndorsement(userId: 'casey', username: 'Casey', action: 'favourite')
    ]);
    data.recommendationRequest = (_, __) async => [endorsed];
    home.start();
    await flush();
    await flush();
    home.dispose();
    final pending = Completer<List<MovieShort>>();
    data.recommendationRequest = (_, __) => pending.future;
    home = HomeController(auth: auth, watchPlans: Plans(cache), service: data);
    expect(home.recommendations.value.data.single.friendEndorsements, isEmpty);
    home.start();
    await flush();
    pending.complete([alien]);
    await flush();
    expect(home.recommendations.value.data, [alien]);
  });

  test(
      'bootstrap cached titles remain visible while refreshing and clear on account change',
      () async {
    home.dispose();
    plans = Plans(cache);
    auth.cachedTrending = [alien];
    final pending = Completer<List<MovieShort>>();
    data.trendingRequest = (_) => pending.future;
    home = HomeController(auth: auth, watchPlans: plans, service: data);
    expect(home.trending.value.data, [alien]);
    home.start();
    expect(home.trending.value.data, [alien]);
    auth.cachedTrending = null;
    auth.select(viewer('second'));
    expect(home.trending.value.data, isEmpty);
    pending.complete([odyssey]);
    await flush();
  });

  for (final size in [0, 20, 400]) {
    test('fresh $size-title bootstrap avoids the duplicate watchlist request',
        () async {
      auth.user = viewer('first').copyWith(
          showWatchlist: const [],
          movieWatchlist: List.generate(
              size,
              (i) =>
                  WatchlistMovie(id: '$i', userId: 'first', movieId: i + 1)));
      auth.activityIncludesRefreshedProfile = true;
      await home.load();
      await flush();
      expect(data.calls.where((c) => c.startsWith('watchlist:')), isEmpty);
      expect(
          home.watchlist.value.data.ids, {for (var i = 1; i <= size; i++) i});
      await home.load(refreshRecommendations: true);
      await flush();
      expect(data.calls.where((c) => c.startsWith('watchlist:')),
          ['watchlist:first']);
      expect(home.watchlist.value.data.ids, isEmpty);
    });
  }

  test('bootstrap completion preserves an in-flight watchlist edit', () async {
    auth.activityIncludesRefreshedProfile = true;
    auth.user = viewer('first')
        .copyWith(movieWatchlist: const [], showWatchlist: const []);
    final loading = home.load();
    home.setWatchlistMembership(13, true, pending: true);
    await loading;
    await flush();
    expect(home.watchlist.value.data.ids, {13});
    expect(home.watchlist.value.data.pending, {13});
    home.finishWatchlistUpdate(13);
    expect(home.watchlist.value.data.ids, {13});
    expect(home.watchlist.value.data.pending, isEmpty);
  });

  test('stale or omitted bootstrap membership uses the endpoint', () async {
    auth.user = viewer('first').copyWith(movieWatchlist: const []);
    await home.load();
    await flush();
    expect(data.calls, contains('watchlist:first'));
    auth.activityIncludesRefreshedProfile = true;
    auth.select(viewer('second'));
    await home.load();
    await flush();
    expect(data.calls, contains('watchlist:second'));
  });

  test('bootstrap is consumed once and account changes replace membership',
      () async {
    auth.activityIncludesRefreshedProfile = true;
    auth.user = viewer('first')
        .copyWith(showWatchlist: const [], movieWatchlist: const [
      WatchlistMovie(id: '1', userId: 'first', movieId: 13),
      WatchlistMovie(id: '2', userId: 'first', movieId: 14, removed: true),
    ]);
    await home.load();
    await flush();
    expect(home.watchlist.value.data.ids, {13});
    await home.load();
    await flush();
    expect(data.calls.where((c) => c.startsWith('watchlist:')),
        ['watchlist:first']);
    auth.select(viewer('second')
        .copyWith(movieWatchlist: const [], showWatchlist: const []));
    await home.load();
    await flush();
    expect(home.watchlist.value.data.ids, isEmpty);
    expect(data.calls, isNot(contains('watchlist:second')));
  });

  test('a failed details read leaves the ranked movie usable', () async {
    data.detailsPending = true;
    await home.load();
    expect(home.trending.value.data, [alien]);
    data.details.completeError(StateError('offline'));
    await flush();
    expect(home.trending.value.data, [alien]);
    expect(home.trending.value.error, isNull);
    expect(home.trending.value.loading, isFalse);
  });

  for (final switchAccount in [true, false]) {
    test(
        'late details cannot overwrite a newer chart (account change: $switchAccount)',
        () async {
      data.detailsPending = true;
      home.start();
      await flush();
      expect(home.trending.value.data, [alien]);
      data.detailsPending = false;
      data.trendingRequest = (_) async => [odyssey, alien];
      if (switchAccount) {
        auth.select(viewer('second'));
        await flush();
      } else {
        await home.load(refreshRecommendations: true);
      }
      data.details
          .complete([const MovieShort(id: 13, name: 'Alien', voteAverage: 1)]);
      await flush();
      expect(home.trending.value.data, [odyssey, alien]);
      expect(home.trending.value.data.last.voteAverage, isNull);
    });
  }

  test('mixed trending separates movie/show membership and friend results',
      () async {
    auth.user = viewer('first').copyWith(showWatchlist: [
      {'showId': 348, 'removed': false}
    ]);
    data.savedIds = {-348};
    data.trendingRequest = (_) async =>
        [alien, const MovieShort(id: 13, name: 'A show', mediaType: 'SHOW')];
    await home.load();
    await flush();
    expect(home.watchlist.value.data.ids, contains(-348));
    await home.showHeroPage(0);
    expect(data.calls.where((call) => call.startsWith('friends:')).toList(),
        ['friends:first:13']);
    expect(data.calls, contains('show-friends:first:13'));
    expect(home.friendActivity(-13).value.data.single.profileBadges,
        ['fixture-border']);
    expect(home.friendActivity(13).value.data, isEmpty);
    expect(home.friendActivityLoaded(-13), isTrue);
  });

  test('a film-only profile cannot stand in for complete saved membership',
      () async {
    auth.activityIncludesRefreshedProfile = true;
    auth.user = viewer('first').copyWith(movieWatchlist: const []);
    data.savedIds = {13, -13};
    await home.load();
    await flush();
    expect(data.calls, contains('watchlist:first'));
    expect(home.watchlist.value.data.ids, {13, -13});
  });

  test('explicit friend activity requests fetch ahead and reuse empty results',
      () async {
    data.trendingRequest = (_) async =>
        List.generate(12, (i) => MovieShort(id: i + 1, name: 'Movie ${i + 1}'));
    await home.load();
    await flush();
    List<String> reads() =>
        data.calls.where((c) => c.startsWith('friends:')).toList();
    expect(reads(), isEmpty,
        reason: 'Home load does not request friend activity');
    await home.showHeroPage(0);
    expect(reads(), ['friends:first:1', 'friends:first:2']);
    await home.showHeroPage(1);
    expect(reads(), ['friends:first:1', 'friends:first:2', 'friends:first:3']);
    await home.showHeroPage(0);
    expect(reads(), hasLength(3));
    await home.showHeroPage(11);
    expect(reads().last, 'friends:first:12');
    expect(reads(), hasLength(4));
  });

  test(
      'rapid page changes coalesce pending reads and refresh invalidates old results',
      () async {
    data.trendingRequest = (_) async => [alien, odyssey];
    final pending = Completer<List<FriendMediaInteraction>>();
    data.friendRequest = (_, __) => pending.future;
    await home.load();
    final initial = home.showHeroPage(0);
    final swipe = home.showHeroPage(1);
    expect(data.calls.where((c) => c.startsWith('friends:')), hasLength(2));
    data.friendRequest = (_, __) async => [];
    await home.load(refreshRecommendations: true);
    await flush();
    pending.complete([
      const FriendMediaInteraction(
          userId: 'old', username: 'Old', onWatchlist: true, favourited: false)
    ]);
    await initial;
    await swipe;
    expect(home.friendInteractions[odyssey.id], isNull,
        reason:
            'stale results are discarded without starting new Home friend reads');
    expect(data.calls.where((c) => c.startsWith('friends:')), hasLength(2));
    await home.showHeroPage(1);
    await home.showHeroPage(0);
    expect(data.calls.where((c) => c.startsWith('friends:')), hasLength(4));
  });

  test('failed visible activity can be retried without rereading its neighbour',
      () async {
    data.trendingRequest = (_) async => [alien, odyssey];
    data.friendRequest = (_, id) =>
        id == alien.id ? Future.error(StateError('offline')) : Future.value([]);
    await home.load();
    await flush();
    await home.showHeroPage(0);
    expect(home.friendActivity(alien.id).value.error, isNotNull);
    data.friendRequest = (_, __) async => [];
    await home.retryFriendActivity(alien);
    expect(home.friendActivityLoaded(alien.id), true);
    expect(home.friendActivity(alien.id).value.error, isNull);
    expect(data.calls.where((c) => c == 'friends:first:14'), hasLength(1));
  });

  test('remount does not resume friend activity requests', () async {
    data.trendingRequest = (_) async =>
        [alien, odyssey, const MovieShort(id: 15, name: 'Obsession')];
    await home.load();
    await home.showHeroPage(2);
    await home.load(refreshRecommendations: true);
    await flush();
    home.dispose();
    data.calls.clear();
    home = HomeController(auth: auth, watchPlans: Plans(cache), service: data);
    home.start();
    await flush();
    expect(data.calls.where((c) => c.startsWith('friends:')), isEmpty);
    expect(home.friendActivityLoaded(alien.id), false);
  });

  test('failed full-library hydration does not fail independent Home sections',
      () async {
    auth.libraryRequest = () async => false;
    await home.load();
    await flush();
    expect(home.recommendations.value.data, [odyssey]);
    expect(home.recommendations.value.error, isNull);
    expect(home.latestDiary.value.loading, false);
    expect(home.latestDiary.value.error, isNull);
    expect(home.watchlist.value.loading, false);
    expect(home.watchlist.value.error, isNull);
    expect(home.secondaryError.value, isNull);
    expect(data.calls, containsAll(['diary:first', 'watchlist:first']));
  });

  test('Home sections load after reveal without starting library hydration',
      () async {
    final reveal = Completer<void>();
    final library = Completer<bool>();
    auth.libraryRequest = () => library.future;
    data.savedIds = {13, -13};
    home.dispose();
    home = HomeController(
        auth: auth,
        watchPlans: Plans(cache),
        service: data,
        firstHomeReveal: reveal.future);
    await home.load();
    expect(home.trending.value.data, [alien]);
    expect(auth.libraryReads, 0);
    expect(data.calls, ['continue:first', 'trending:false']);
    reveal.complete();
    await flush();
    expect(auth.libraryReads, 0);
    expect(library.isCompleted, false);
    expect(home.recommendations.value.data, [odyssey]);
    expect(home.recommendations.value.loading, false);
    expect(home.latestDiary.value.loading, false);
    expect(home.watchlist.value.loading, false);
    expect(home.watchlist.value.data.ids, {13, -13},
        reason: 'film and TV membership arrive without the full library');
    expect(
        data.calls,
        containsAll([
          'diary:first',
          'recommendations:first:false',
          'watchlist:first',
        ]));
    library.complete(false);
    await flush();
    expect(home.recommendations.value.data, [odyssey]);
    expect(home.secondaryError.value, isNull);
    expect(auth.libraryReads, 0);
  });

  test('a slow recommendation read does not hold the latest diary section',
      () async {
    final library = Completer<bool>();
    final picks = Completer<List<MovieShort>>();
    auth.libraryRequest = () => library.future;
    data.recommendationRequest = (_, __) => picks.future;
    const entry = MovieWatchEntry(
        id: 'alien-viewing', userId: 'first', movieId: 13, removed: false);
    data.diaryRequest = (_) async => entry;
    await home.load();
    await flush();
    expect(home.latestDiary.value.data, entry);
    expect(home.latestDiary.value.loading, false);
    expect(home.watchlist.value.loading, false);
    expect(home.recommendations.value.loading, true);
    expect(library.isCompleted, false);
    picks.complete([odyssey]);
    await flush();
    expect(home.recommendations.value.data, [odyssey]);
    expect(library.isCompleted, false);
    library.complete(true);
  });

  test('an account change before reveal starts only the current viewer’s reads',
      () async {
    final reveal = Completer<void>();
    home.dispose();
    home = HomeController(
        auth: auth,
        watchPlans: Plans(cache),
        service: data,
        firstHomeReveal: reveal.future);
    home.start();
    await flush();
    auth.select(viewer('second'));
    await flush();
    reveal.complete();
    await flush();
    expect(data.calls, isNot(contains('recommendations:first:false')));
    expect(data.calls, isNot(contains('diary:first')));
    expect(data.calls, isNot(contains('watchlist:first')));
    expect(
        data.calls,
        containsAll([
          'recommendations:second:false',
          'diary:second',
          'watchlist:second'
        ]));
    expect(auth.libraryReads, 0);
  });

  test('disposing before reveal does not start deferred Home or library reads',
      () async {
    final reveal = Completer<void>();
    home.dispose();
    home = HomeController(
        auth: auth,
        watchPlans: Plans(cache),
        service: data,
        firstHomeReveal: reveal.future);
    await home.load();
    home.dispose();
    reveal.complete();
    await flush();
    expect(auth.libraryReads, 0);
    expect(data.calls, ['continue:first', 'trending:false']);
  });

  test('a held plan and trending response do not block personal Home data',
      () async {
    final planGate = Completer<void>();
    final trendingGate = Completer<List<MovieShort>>();
    plans.request = () => planGate.future;
    data.trendingRequest = (_) => trendingGate.future;
    final opening = home.load();
    await flush();
    await flush();
    expect(planGate.isCompleted, false);
    expect(trendingGate.isCompleted, false);
    expect(home.trending.value.loading, true);
    expect(auth.libraryReads, 0);
    expect(data.calls, contains('recommendations:first:false'));
    expect(data.calls, contains('continue:first'));
    expect(home.recommendations.value.data, [odyssey]);
    trendingGate.complete([alien]);
    await opening;
    expect(home.trending.value.data, [alien]);
    expect(planGate.isCompleted, false);
    planGate.complete();
    await flush();
    expect(auth.libraryReads, 0);
  });

  test('trending becomes usable while independent recommendations are pending',
      () async {
    final pending = Completer<List<MovieShort>>();
    data.recommendationRequest = (_, __) => pending.future;
    await home.load();
    expect(home.trending.value.data, [alien]);
    expect(home.trending.value.loading, false);
    expect(home.recommendations.value.loading, true);
    await flush();
    expect(home.continueWatching.value.loading, false);
    var trendingChanges = 0;
    home.trending.addListener(() => trendingChanges++);
    pending.complete([odyssey]);
    await flush();
    expect(home.recommendations.value.data, [odyssey]);
    expect(home.recommendations.value.loading, false);
    expect(trendingChanges, 0,
        reason: 'optional completion never notifies trending');
  });

  test('a pull updates Home while the full profile is still pending', () async {
    await home.load();
    await flush();
    data.calls.clear();
    final profile = auth.profileGate = Completer<void>();
    data.trendingRequest = (_) async => [odyssey];
    var done = false;
    final pull = home
        .load(refreshRecommendations: true, showFullLoading: false)
        .then((_) {
      done = true;
    });
    await flush();
    try {
      expect(auth.profiles, 1);
      expect(
          data.calls,
          containsAll([
            'continue:first',
            'trending:true',
            'recommendations:first:true',
            'diary:first',
            'watchlist:first'
          ]));
      expect(home.trending.value.data, [odyssey]);
      expect(done, isTrue);
      expect(auth.libraryReads, 0, reason: 'one profile read covers the pull');
    } finally {
      profile.complete();
      await pull;
    }
  });

  test('late full-load results cannot overwrite a newer refresh', () async {
    final oldTrending = Completer<List<MovieShort>>();
    final oldRecommendations = Completer<List<MovieShort>>();
    data.trendingRequest =
        (refresh) => refresh ? Future.value([odyssey]) : oldTrending.future;
    data.recommendationRequest = (_, refresh) =>
        refresh ? Future.value([alien]) : oldRecommendations.future;
    final old = home.load();
    await home.load(refreshRecommendations: true, showFullLoading: false);
    await flush();
    oldTrending.complete([alien]);
    oldRecommendations.complete([odyssey]);
    await old;
    await flush();
    expect(home.trending.value.data, [odyssey]);
    expect(home.recommendations.value.data, [alien]);
    expect(auth.profiles, 1);
  });

  test(
      'logout clears private sections and rejects same-account late results after relogin',
      () async {
    home.start();
    await flush();
    final pending = Completer<List<MovieShort>>();
    data.recommendationRequest = (_, __) => pending.future;
    await home.load();
    final oldSession = home.session;
    auth.select(null);
    expect(home.recommendations.value.data, isEmpty);
    expect(home.friendInteractions, isEmpty);
    expect(home.watchlist.value.data.ids, isEmpty);
    data.recommendationRequest = (_, __) async => [alien];
    auth.select(viewer('first'));
    await flush();
    pending.complete([odyssey]);
    await flush();
    expect(home.recommendations.value.data, [alien]);
    expect(home.ownsSession(oldSession), false);
  });

  test(
      'a different account never receives pending friend activity from the previous viewer',
      () async {
    final pending = Completer<List<FriendMediaInteraction>>();
    data.friendRequest =
        (id, _) => id == 'first' ? pending.future : Future.value([]);
    home.start();
    await flush();
    unawaited(home.showHeroPage(0));
    auth.select(viewer('second'));
    await flush();
    pending.complete([
      const FriendMediaInteraction(
          userId: 'private',
          username: 'Private',
          onWatchlist: true,
          favourited: false,
          profileBadges: ['EARLY_ADOPTER'])
    ]);
    await flush();
    expect(home.userId, 'second');
    expect(home.friendInteractions[alien.id] ?? [], isEmpty);
  });

  test(
      'disposal ignores pending requests without notifying disposed section listeners',
      () async {
    final pending = Completer<List<MovieShort>>();
    data.trendingRequest = (_) => pending.future;
    final loading = home.load();
    var changes = 0;
    home.trending.addListener(() => changes++);
    home.dispose();
    pending.complete([alien]);
    await loading;
    await flush();
    expect(changes, 0);
  });

  test(
      'section failures retain content, while permission denial removes private picks',
      () async {
    await home.load();
    await flush();
    data.recommendationRequest = (_, __) => Future.error(StateError('offline'));
    await home.load(refreshRecommendations: true);
    await flush();
    expect(home.recommendations.value.data, [odyssey]);
    expect(home.recommendations.value.loading, false);
    expect(home.secondaryError.value, isNotNull);
    data.recommendationRequest = (_, __) => Future.error(const ApiException(
        statusCode: 403, code: 'FORBIDDEN', message: 'Denied'));
    await home.load(refreshRecommendations: true);
    await flush();
    expect(home.recommendations.value.data, isEmpty);
    data.recommendationRequest = (_, __) async => [alien];
    await home.load(refreshRecommendations: true);
    await flush();
    expect(home.recommendations.value.data, [alien]);
    expect(home.secondaryError.value, isNull);
  });

  test(
      'notification/profile-only signals do not reload Home; resume reuses its profile',
      () async {
    home.start();
    await flush();
    data.calls.clear();
    auth.select(viewer('first'));
    await flush();
    expect(data.calls, isEmpty);
    auth.activity(refreshed: true);
    await flush();
    expect(auth.profiles, 0);
    expect(data.calls, contains('recommendations:first:true'));
    auth.activity();
    await flush();
    expect(auth.profiles, 1,
        reason: 'action-driven refresh still reloads profile');
    await home.load(refreshRecommendations: true);
    await flush();
    expect(auth.profiles, 2, reason: 'manual refresh remains explicit');
  });

  test(
      'watchlist changes leave trending, diary, recommendations and progress alone',
      () async {
    home.start();
    await flush();
    final plans = (home.watchPlans as Plans).loads.length;
    data.calls.clear();
    auth.markChanged(ActivityArea.watchlist);
    await flush();
    expect(auth.profiles, 0);
    expect(data.calls.where((c) => !c.startsWith('watchlist:')), isEmpty);
    expect((home.watchPlans as Plans).loads, hasLength(plans));
    expect(home.trending.value.data, [alien]);
    data.calls.clear();
    auth.markChanged(ActivityArea.showProgress);
    await flush();
    expect(data.calls, ['continue:first']);
    expect(home.trending.value.data, [alien]);
  });

  test(
      'same-account remount restores data and only revalidates Continue Watching',
      () async {
    await home.load();
    await flush();
    home.dispose();
    data.calls.clear();
    home = HomeController(auth: auth, watchPlans: Plans(cache), service: data);
    home.start();
    await flush();
    expect(home.trending.value.data, [alien]);
    expect(home.recommendations.value.data, [odyssey]);
    expect(data.calls, ['continue:first']);
    expect((home.watchPlans as Plans).loads, [false]);
    home.dispose();
    auth.select(viewer('second'));
    home = HomeController(auth: auth, watchPlans: Plans(cache), service: data);
    expect(home.trending.value.data, isEmpty);
    home.start();
    await flush();
    expect(data.calls, contains('recommendations:second:false'));
  });

  test('activity changed off-screen refreshes a restored snapshot exactly once',
      () async {
    await home.load();
    await flush();
    home.dispose();
    auth.activity(refreshed: true);
    data.calls.clear();
    home = HomeController(auth: auth, watchPlans: Plans(cache), service: data);
    expect(home.trending.value.data, [alien]);
    home.start();
    await flush();
    expect(data.calls.where((call) => call == 'recommendations:first:true'),
        hasLength(1));
    expect(auth.profiles, 0,
        reason: 'fresh resume profile remains reusable after remount');
  });

  test('a remount revalidates optional sections left pending on disposal',
      () async {
    final pending = Completer<List<MovieShort>>();
    data.recommendationRequest = (_, __) => pending.future;
    await home.load();
    home.dispose();
    data.recommendationRequest = (_, __) async => [alien];
    home = HomeController(auth: auth, watchPlans: Plans(cache), service: data);
    home.start();
    await flush();
    expect(home.recommendations.value.data, [alien]);
    pending.complete([odyssey]);
    await flush();
    expect(home.recommendations.value.data, [alien]);
  });

  test('friend replies notify only their own movie and preserve badge data',
      () async {
    data.trendingRequest = (_) async => [alien, odyssey];
    final first = Completer<List<FriendMediaInteraction>>();
    final second = Completer<List<FriendMediaInteraction>>();
    data.friendRequest =
        (_, id) => id == alien.id ? first.future : second.future;
    await home.load();
    unawaited(home.showHeroPage(0));
    var alienChanges = 0, odysseyChanges = 0;
    home.friendActivity(alien.id).addListener(() => alienChanges++);
    home.friendActivity(odyssey.id).addListener(() => odysseyChanges++);
    first.complete([
      const FriendMediaInteraction(
          userId: 'friend',
          username: 'Fictional',
          onWatchlist: true,
          favourited: false,
          profileBadges: ['EARLY_ADOPTER'])
    ]);
    await flush();
    expect(alienChanges, 1);
    expect(odysseyChanges, 0);
    expect(home.friendInteractions[alien.id]!.single.profileBadges,
        ['EARLY_ADOPTER']);
    second.complete([]);
    await flush();
    expect(alienChanges, 1);
    expect(odysseyChanges, 1);
  });

  test(
      'explicit recommendation failure ends loading without discarding earlier picks',
      () async {
    await home.load();
    await flush();
    data.recommendationRequest = (_, __) => Future.error(StateError('offline'));
    await expectLater(home.refreshRecommendations(), throwsStateError);
    expect(home.recommendations.value.loading, false);
    expect(home.recommendations.value.data, [odyssey]);
    expect(
        () => home.recommendations.value.data.clear(), throwsUnsupportedError);
  });
}
