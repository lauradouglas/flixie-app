import 'package:flixie_app/features/movies/models/title_video.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/models/movie_list.dart';
import 'package:flixie_app/features/movies/data/media_review_service.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/features/movies/data/show_detail_service.dart';
import 'package:flixie_app/features/movies/presentation/controllers/show_detail_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/models/favorite_movie.dart';
import 'package:flixie_app/models/watched_movie.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

class ShowAuth extends ChangeNotifier implements AuthProvider {
  int changes = 0, updates = 0;
  void notifyOnly() => notifyListeners();
  @override
  int get activityVersion => changes;
  @override
  void markActivityChanged() => changes++;
  @override
  void updateUserList(
      {List<WatchedMovie>? watchedMovies,
      List<dynamic>? watchedShows,
      List<WatchlistMovie>? movieWatchlist,
      List<dynamic>? showWatchlist,
      List<FavoriteMovie>? favoriteMovies,
      List<dynamic>? favoriteShows,
      List<dynamic>? favoritePeople}) {
    updates++;
    account = account!.copyWith(
        showWatchlist: showWatchlist ?? account!.showWatchlist,
        favoriteShows: favoriteShows ?? account!.favoriteShows);
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
  User? account = const User(
      id: 'viewer',
      username: 'Fixture',
      email: '',
      iconColorId: 0,
      completedSetup: true,
      darkMode: true);
  @override
  User? get dbUser => account;
  void select(String? id) {
    account = id == null
        ? null
        : User(
            id: id,
            username: 'Fixture',
            email: '',
            iconColorId: 0,
            completedSetup: true,
            darkMode: true);
    notifyListeners();
  }
}

class ShowData extends ShowDetailService {
  int? knownReviewCount;
  @override
  Future<List<TitleVideo>> extras(int id, String region) async => [];
  final summaries = <int, Completer<TvShow>>{};
  final full = <String, Completer<TvShow>>{};
  final calls = <String, int>{};
  final seasonReads = <int, Completer<TvSeason>>{};
  @override
  Future<TvSeason> season(int showId, TvSeason index) {
    call('season-${index.seasonNumber}');
    return seasonReads
        .putIfAbsent(index.seasonNumber, () => Completer())
        .future;
  }

  bool creditsFail = false, listsFail = false;
  Completer<List<MovieList>>? listsGate;
  void call(String name) => calls.update(name, (n) => n + 1, ifAbsent: () => 1);
  @override
  Future<TvShow> preview(int id,
      {required Future<void> details, required bool Function() needed}) {
    call('summary');
    return summaries.putIfAbsent(id, () => Completer()).future;
  }

  @override
  Future<TvShow> details(int id, String? viewer) {
    call('details');
    return full.putIfAbsent('$id:$viewer', () => Completer()).future;
  }

  @override
  Future<TvShowCredits> credits(int id) async {
    call('cast');
    if (creditsFail) throw StateError('offline');
    return const TvShowCredits(cast: [], crew: []);
  }

  @override
  Future<List<WatchProvider>> providers(int id, String region) async {
    call('providers');
    return [];
  }

  @override
  Future<TitleReviewPage> reviews(int id, String? viewer) async {
    call('reviews');
    return const TitleReviewPage([]);
  }

  @override
  Future<List<WatchProvider>> userProviders(String viewer) async => [];
  @override
  Future<Map<String, dynamic>?> rating(int id, String viewer) async =>
      {'rating': 8};
  @override
  Future<TvShowFriendSummary?> friends(int id) async {
    call('friends');
    return knownReviewCount == null
        ? null
        : TvShowFriendSummary(reviewCount: knownReviewCount);
  }

  @override
  Future<List<MovieList>> containingLists(String viewer, int id) async {
    if (listsFail) throw const ApiException(statusCode: 403, message: 'denied');
    if (listsGate != null) return listsGate!.future;
    return [];
  }

  void ready(int id, String viewer, {String name = 'Alien: Earth'}) {
    summaries
        .putIfAbsent(id, () => Completer())
        .complete(TvShow(id: id, name: 'Summary $name'));
    full
        .putIfAbsent('$id:$viewer', () => Completer())
        .complete(TvShow(id: id, name: name));
  }
}

Future<void> flush() => Future<void>.delayed(Duration.zero);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  late ShowAuth auth;
  late ShowData service;
  late ShowDetailController data;
  setUp(() {
    auth = ShowAuth();
    service = ShowData();
    data = ShowDetailController(auth: auth, service: service);
  });
  tearDown(() {
    data.dispose();
    auth.dispose();
  });
  test(
      'a 23-season index requests the active season first and ignores stale responses',
      () async {
    final loading = data.load('1');
    service.summaries[1]!.complete(const TvShow(id: 1, name: 'Public'));
    service.full['1:viewer']!.complete(TvShow.fromJson({
      'id': 1,
      'name': 'Grey’s Anatomy',
      'seasons': [
        for (var s = 1; s <= 23; s++)
          {
            'id': s,
            'seasonNumber': s,
            'episodeCount': 2,
            'catalogueEpisodeCount': 2,
            'episodesPending': true,
            'watchedEpisodeCount': s < 22
                ? 2
                : s == 22
                    ? 1
                    : 0,
            if (s == 22)
              'progress': [
                {
                  'episodeId': 2201,
                  'episodeNumber': 1,
                  'watched': true,
                  'watchedAt': '2026-01-01',
                  'rating': 8
                }
              ]
          }
      ],
    }));
    await loading;
    expect(data.selectedSeasonNumber, 22);
    expect(service.seasonReads.keys, [22]);
    final index = data.show!.seasons[21];
    final response = {
      'id': 22,
      'seasonNumber': 22,
      'catalogueEpisodeCount': 2,
      'episodes': [
        for (var e = 1; e <= 2; e++)
          {
            'id': 2200 + e,
            'episodeNumber': e,
            'seasonNumber': 22,
            'airDate': '2025-01-01'
          }
      ]
    };
    expect(
        () => index.resolve({...response, 'episodes': []}), throwsStateError);
    final same = data.selectSeason(22);
    expect(service.calls['season-22'], 1);
    final late = data.selectSeason(23);
    service.seasonReads[22]!.complete(index.resolve(response));
    expect(await same, isTrue);
    expect(data.selectedSeasonNumber, 23);
    final progress = TvShowEpisodeProgress(data.show!);
    expect(progress.watchedCount, 43);
    expect(progress.nextReleased?.id, 2202);
    expect(progress.loggedEpisodes.single.userRating, 8);
    expect(progress.loggedEpisodes.single.watchedAt?.year, 2026);
    expect(progress.isCaughtUp, isFalse);
    auth.select('other');
    service.full['1:other']!
        .complete(const TvShow(id: 1, name: 'Other viewer'));
    service.seasonReads[23]!.complete(index.resolve(response));
    expect(await late, isFalse);
    await flush();
    expect(data.show!.name, 'Other viewer');
    expect(data.show!.seasons, isEmpty);
  });

  test(
      'summary is useful while full detail is pending; late summary cannot overwrite full',
      () async {
    final loading = data.load('1');
    expect(service.calls['friends'], 1);
    expect(service.calls['reviews'], isNull);
    service.summaries[1]!.complete(const TvShow(id: 1, name: 'Useful summary'));
    await flush();
    expect(data.show!.name, 'Useful summary');
    expect(service.calls['reviews'], isNull);
    expect(data.needsReviewFallback, isTrue);
    service.knownReviewCount = 0;
    await data.retrySection('friend activity');
    expect(data.reviewCount, 0);
    expect(data.needsReviewFallback, isFalse);
    expect(service.calls['reviews'], isNull);
    await Future.wait([data.ensureReviews(), data.ensureReviews()]);
    expect(service.calls['reviews'], 1);
    expect(data.isLoading, false);
    expect(data.detailsLoading, true);
    service.full['1:viewer']!
        .complete(const TvShow(id: 1, name: 'Full detail'));
    await loading;
    expect(data.show!.name, 'Full detail');
    expect(data.detailsLoading, false);
  });
  test('full detail wins when summary arrives later', () async {
    final loading = data.load('1');
    service.full['1:viewer']!.complete(const TvShow(id: 1, name: 'Full'));
    await flush();
    expect(service.calls['reviews'], isNull);
    await data.ensureReviews();
    expect(service.calls['reviews'], 1);
    service.summaries[1]!.complete(const TvShow(id: 1, name: 'Old'));
    await loading;
    expect(data.show!.name, 'Full');
    expect(service.calls['reviews'], 1);
  });
  testWidgets(
      'one temporary catalogue failure recovers without a manual refresh',
      (tester) async {
    final loading = data.load('1');
    service.summaries[1]!.complete(const TvShow(id: 1, name: 'Summary'));
    service.full['1:viewer']!.complete(const TvShow(
        id: 1, name: 'Unavailable', episodeMetadataUnavailable: true));
    await tester.pump();
    expect(data.detailsLoading, isTrue);
    expect(data.loadedDetails, isNot(contains('episodes')));
    service.full['1:viewer'] = Completer<TvShow>()
      ..complete(const TvShow(
          id: 1,
          name: 'Recovered',
          seasons: [TvSeason(id: 10, seasonNumber: 1, name: 'Season 1')]));
    await tester.pump(const Duration(seconds: 2));
    await loading;
    expect(service.calls['details'], 2);
    expect(data.show!.seasons.single.id, 10);
    expect(data.detailErrors, isEmpty);
    expect(data.loadedDetails, contains('episodes'));

    service.full['1:viewer'] = Completer<TvShow>()
      ..complete(const TvShow(
          id: 1, name: 'Unavailable', episodeMetadataUnavailable: true));
    final refreshing = data.load('1');
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await refreshing;
    expect(data.detailErrors, contains('episodes'));
    expect(data.show!.seasons.single.id, 10);
    expect(service.calls['details'], 4);
  });
  testWidgets('switching viewers cancels the pending episode retry',
      (tester) async {
    final loading = data.load('1');
    service.summaries[1]!.complete(const TvShow(id: 1, name: 'Summary'));
    service.full['1:viewer']!.complete(const TvShow(
        id: 1, name: 'Unavailable', episodeMetadataUnavailable: true));
    await tester.pump();
    auth.select('other');
    service.full['1:other']!.complete(const TvShow(id: 1, name: 'New viewer'));
    await tester.pump(const Duration(seconds: 2));
    await loading;
    expect(data.show!.name, 'New viewer');
    expect(service.calls['details'], 2);
    expect(data.detailErrors, isEmpty);
  });
  test('section retry fetches only failed cast and clears the error', () async {
    service.creditsFail = true;
    final loading = data.load('1');
    service.ready(1, 'viewer');
    await loading;
    expect(data.detailErrors, contains('cast'));
    final before = Map.of(service.calls);
    service.creditsFail = false;
    await data.retrySection('cast');
    expect(data.detailErrors, isNot(contains('cast')));
    expect(service.calls['cast'], before['cast']! + 1);
    expect(service.calls['summary'], before['summary']);
    expect(service.calls['details'], before['details']);
  });
  test('account changes clear private state and ignore older responses',
      () async {
    final old = data.load('1');
    await flush();
    expect(data.userRating, 8);
    auth.select('other');
    expect(data.userRating, isNull);
    expect(data.show, isNull);
    service.summaries[1]!.complete(const TvShow(id: 1, name: 'Public'));
    service.full['1:viewer']!
        .complete(const TvShow(id: 1, name: 'Private old'));
    await old;
    await flush();
    expect(data.show?.name, isNot('Private old'));
    service.full['1:other']!
        .complete(const TvShow(id: 1, name: 'Other viewer'));
    await flush();
    expect(data.show!.name, 'Other viewer');
  });
  test('different show and disposal reject late work', () async {
    final old = data.load('1');
    final next = data.load('2');
    service.ready(2, 'viewer', name: 'New');
    await next;
    service.ready(1, 'viewer', name: 'Old');
    await old;
    expect(data.show!.id, 2);
    final pending = data.load('3');
    data.dispose();
    service.ready(3, 'viewer');
    await pending;
    expect(data.show, isNull);
  });
  test(
      'overlapping list refresh and account changes cannot publish stale lists',
      () async {
    final loading = data.load('1');
    service.ready(1, 'viewer');
    await loading;
    await flush();
    final gate = Completer<List<MovieList>>();
    service.listsGate = gate;
    final pending = data.loadListsContainingShow('viewer', 1);
    auth.select(null);
    gate.complete([]);
    await pending;
    expect(data.myListsContainingShow, isEmpty);
    expect(data.listsContainingShowLoading, false);
    expect(data.userRating, isNull);
  });
  test('ordinary auth notifications do not reload TV detail', () async {
    final loading = data.load('1');
    service.ready(1, 'viewer');
    await loading;
    final calls = Map.of(service.calls);
    auth.notifyOnly();
    await flush();
    expect(service.calls, calls);
  });
  test('invalid ID ends loading without API work', () async {
    await data.load('nope');
    expect(data.error, 'Invalid show ID.');
    expect(data.isLoading, false);
    expect(service.calls, isEmpty);
  });
}
