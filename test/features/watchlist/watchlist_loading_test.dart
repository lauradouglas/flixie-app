import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/watchlist/data/watchlist_data_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/watchlist/models/watchlist_snapshot.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watchlist_controller.dart';
import 'package:flixie_app/models/user.dart';
import '../../support/watchlist_auth.dart';
import 'watchlist_controller_test.dart' show FixtureData;

const account = User(
    id: 'fictional-owner',
    username: 'Casey',
    email: 'casey@example.invalid',
    iconColorId: 0,
    completedSetup: true,
    darkMode: true);
Map<String, dynamic> savedTitles({bool empty = false}) => {
      'detailsIncluded': true,
      'movieWatchlistWithWatchedStatus': [
        if (!empty)
          {
            'id': 'alien-save',
            'userId': account.id,
            'movieId': 348,
            'watched': true,
            'movie': {
              'id': 348,
              'title': 'Alien',
              'runtime': 117,
              'genres': ['Horror']
            }
          }
      ],
      'showWatchlistWithWatchedStatus': [],
    };

class OpeningAuth extends TestAuth {
  User current = account;
  @override
  void markActivityChanged() {
    activityVersion++;
    notifyListeners();
  }

  @override
  User get dbUser => current;
}

class OpeningData extends FixtureData {
  final owners = <String>[];
  final gates = <Completer<WatchlistSnapshot>>[];
  @override
  Future<WatchlistSnapshot> getSavedTitles(String owner,
      {required bool Function() current}) {
    owners.add(owner);
    final gate = Completer<WatchlistSnapshot>();
    gates.add(gate);
    return gate.future;
  }

  void respond(int index, {bool empty = false}) => gates[index].complete(
      WatchlistSnapshot.fromJson(savedTitles(empty: empty), owners[index]));
}

Future<void> drain() => Future<void>.delayed(Duration.zero);

void main() {
  late OpeningAuth auth;
  late OpeningData data;
  late WatchlistController controller;
  setUp(() {
    auth = OpeningAuth();
    data = OpeningData();
    controller = WatchlistController(
        auth: auth, service: data, scheduleAfterFrame: (_) {});
  });
  tearDown(() {
    controller.dispose();
    auth.dispose();
  });

  test(
      'saved titles and watched filters work while favourites and diary stay pending',
      () async {
    controller.loadWatchlist();
    controller.loadWatchlist();
    expect(controller.loading, isTrue);
    expect(controller.hasSavedTitles, isFalse);
    expect(data.owners, [account.id]);
    data.respond(0);
    await drain();
    expect(controller.loading, isFalse);
    expect(controller.allWatchlist.single.movie?.title, 'Alien');
    controller.updateFilters((f) => f.tab = 3);
    expect(controller.visibleItems, hasLength(1));
    expect(controller.user!.isMovieWatched(348), isTrue);
    expect(auth.dbUser.movieWatchlist, isNull);
    expect(auth.dbUser.watchedMovies, isNull);
    expect(auth.dbUser.favoriteMovies, isNull);
    expect(auth.dbUser.hasLibrarySnapshot, isFalse);
  });

  test(
      'ready saved and watched collections bypass favourites without another read',
      () {
    final ready = WatchlistSnapshot.fromJson(savedTitles(), account.id)
        .forSelection(account);
    auth.current = ready;
    controller.loadWatchlist();
    expect(controller.loading, isFalse);
    expect(controller.allWatchlist.single.movie?.title, 'Alien');
    expect(data.owners, isEmpty);
    expect(auth.dbUser.hasLibrarySnapshot, isFalse);
  });

  test(
      'saved lists alone still fetch watched flags rather than claiming unwatched',
      () async {
    auth.current = account.copyWith(movieWatchlist: [], showWatchlist: []);
    controller.loadWatchlist();
    expect(controller.loading, isTrue);
    data.respond(0);
    await drain();
    expect(controller.user!.isMovieWatched(348), isTrue);
    expect(auth.dbUser.watchedMovies, isNull);
  });

  test('failed initial read stays unknown, retry can confirm an empty list',
      () async {
    controller.loadWatchlist();
    data.gates.first.completeError(StateError('offline'));
    await drain();
    expect(controller.loading, isFalse);
    expect(controller.hasSavedTitles, isFalse);
    expect(controller.loadError, isNotNull);
    final retry = controller.refreshWatchlist();
    data.respond(1, empty: true);
    await retry;
    expect(controller.hasSavedTitles, isTrue);
    expect(controller.visibleItems, isEmpty);
    expect(controller.loadError, isNull);
    expect(data.owners, hasLength(2));
  });

  test(
      'unrelated activity neither invalidates a pending read nor reloads saved titles',
      () async {
    auth.addListener(controller.onUserChanged);
    controller.loadWatchlist();
    auth.markChanged(ActivityArea.social);
    data.respond(0);
    await drain();
    expect(controller.allWatchlist.single.movieId, 348);
    auth.markChanged(ActivityArea.plans);
    auth.markChanged(ActivityArea.recommendations);
    expect(data.owners, hasLength(1));
    auth.markChanged(ActivityArea.watchlist);
    expect(data.owners, hasLength(2));
    data.respond(1, empty: true);
    await drain();
    expect(controller.allWatchlist, isEmpty);
  });

  test('a delayed read cannot restore another account’s titles', () async {
    controller.loadWatchlist();
    auth.current = account.copyWith(id: 'other-owner');
    controller.onUserChanged();
    expect(controller.loading, isTrue);
    expect(controller.allWatchlist, isEmpty);
    data.respond(0);
    await drain();
    expect(controller.allWatchlist, isEmpty);
    data.respond(1, empty: true);
    await drain();
    expect(controller.hasSavedTitles, isTrue);
    expect(controller.allWatchlist, isEmpty);
  });

  test(
      'an edit during loading supersedes the old response and starts a current read',
      () async {
    controller.loadWatchlist();
    auth.activityVersion++;
    controller.onUserChanged();
    expect(data.owners, hasLength(2));
    data.respond(0);
    await drain();
    expect(controller.loading, isTrue);
    data.respond(1, empty: true);
    await drain();
    expect(controller.loading, isFalse);
    expect(controller.allWatchlist, isEmpty);
  });

  test(
      'a ready full profile takes over without waiting for an older narrow read',
      () async {
    controller.loadWatchlist();
    auth.current = account.copyWith(
        movieWatchlist: [],
        showWatchlist: [],
        watchedMovies: [],
        watchedShows: []);
    controller.onUserChanged();
    expect(controller.hasSavedTitles, isTrue);
    expect(controller.loading, isFalse);
    data.respond(0);
    await drain();
    expect(controller.visibleItems, isEmpty);
  });

  test('refresh retains titles on failure and never requests the full profile',
      () async {
    controller.loadWatchlist();
    data.respond(0);
    await drain();
    final refresh = controller.refreshWatchlist();
    expect(controller.allWatchlist, hasLength(1));
    data.gates[1].completeError(StateError('offline'));
    await refresh;
    expect(controller.allWatchlist, hasLength(1));
    expect(controller.loadError, isNotNull);
    expect(data.owners, hasLength(2));
  });

  test(
      'an edit starts a separate transport read instead of coalescing with stale data',
      () async {
    final oldResponse = Completer<http.Response>();
    var reads = 0;
    ApiClient.useClientForTesting(MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/users/${account.id}/watchlists');
      expect(request.url.queryParameters,
          {'includeDetails': 'true', 'view': 'saved'});
      reads++;
      if (reads == 1) return oldResponse.future;
      return http.Response(jsonEncode(savedTitles(empty: true)), 200);
    }));
    addTearDown(() => ApiClient.useClientForTesting(null));
    final live = WatchlistController(
        auth: auth,
        service: const WatchlistDataService(),
        scheduleAfterFrame: (_) {});
    addTearDown(live.dispose);
    live.loadWatchlist();
    await drain();
    auth.activityVersion++;
    live.onUserChanged();
    await drain();
    expect(reads, 2);
    expect(live.hasSavedTitles, isTrue);
    expect(live.allWatchlist, isEmpty);
    oldResponse.complete(http.Response(jsonEncode(savedTitles()), 200));
    await drain();
    expect(live.allWatchlist, isEmpty,
        reason: 'The pre-edit Alien response is obsolete');
  });

  test('malformed or foreign saved data cannot masquerade as an empty list',
      () {
    for (final data in [
      <String, dynamic>{},
      {'movieWatchlistWithWatchedStatus': []},
      {
        ...savedTitles(),
        'movieWatchlistWithWatchedStatus': [
          {
            'movieId': 348,
            'userId': 'other',
            'watched': true,
            'movie': {'id': 348, 'title': 'Alien'}
          }
        ]
      }
    ]) {
      expect(() => WatchlistSnapshot.fromJson(data, account.id),
          throwsFormatException);
    }
  });
}
