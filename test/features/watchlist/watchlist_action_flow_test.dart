import 'dart:async';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/show.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import '../../support/api_fixture.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import '../movies/movie_detail_action_flow_test.dart' show ActionAnalytics;
import 'watchlist_partial_library_actions_test.dart' show ActionAuth;
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/watchlist/data/watchlist_data_service.dart';
import 'package:flixie_app/features/watchlist/data/watchlist_batches.dart';
import 'package:flixie_app/features/watchlist/models/watchlist_snapshot.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watchlist_controller.dart';
import 'package:flixie_app/features/watchlist/presentation/watchlist_action_flow.dart';
import 'package:flixie_app/models/favorite_movie.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watched_movie.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../support/watchlist_auth.dart';

class ShowAuth extends TestAuth {
  List<dynamic> savedShows = [
    {
      'showId': 124958,
      'show': {
        'id': 124958,
        'name': 'Alien: Earth',
        'posterPath': '/fixture.jpg',
        'firstAirDate': '2025-08-12',
        'numberOfSeasons': 1,
        'episodeRuntime': 60,
        'genres': ['Science Fiction']
      }
    },
  ];

  @override
  User get dbUser =>
      super.dbUser.copyWith(movieWatchlist: [], showWatchlist: savedShows);

  @override
  void updateUserList(
      {List<WatchedMovie>? watchedMovies,
      List<dynamic>? watchedShows,
      List<WatchlistMovie>? movieWatchlist,
      List<dynamic>? showWatchlist,
      List<FavoriteMovie>? favoriteMovies,
      List<dynamic>? favoriteShows,
      List<dynamic>? favoritePeople}) {
    savedShows = showWatchlist ?? savedShows;
    notifyListeners();
  }
}

class ShowData extends WatchlistDataService {
  bool fail = false;
  final calls = <(String, int)>[];

  @override
  Future<dynamic> removeShowFromWatchlist(String userId, int showId) async {
    calls.add((userId, showId));
    if (fail) throw Exception('Fixture unavailable');
    return null;
  }
}

class AddShowData extends WatchlistDataService {
  final saves = <(String, int)>[];
  @override
  Future<List<MovieShort>> searchTitles(String query) async => const [
        MovieShort(
            id: 1,
            name: 'The Bear',
            mediaType: 'show',
            releaseDate: '2022-06-23',
            runtime: 32)
      ];
  @override
  Future<void> addShowToWatchlist(String owner, int id) async {
    saves.add((owner, id));
  }

  @override
  Future<List<TvShow>> getShows(List<int> ids) async => [];
}

class ClearData extends WatchlistDataService {
  final gate = Completer<void>();
  final calls = <List<int>>[];

  @override
  Future<WatchlistSnapshot> getSavedTitles(String owner,
      {required bool Function() current}) async {
    refreshes++;
    return WatchlistSnapshot([
      for (final id in [3, for (var i = 26; i <= 50; i++) i, 52])
        WatchlistMovie(id: '$id', userId: owner, movieId: id)
    ], [], {
      for (var i = 26; i <= 50; i++) i
    });
  }

  int refreshes = 0;
  @override
  Future<ClearedFilms> clearWatched(List<int> movieIds) async {
    calls.add(movieIds);
    await gate.future;
    if (movieIds.first == 26) {
      throw const ApiException(statusCode: 0, message: 'offline');
    }
    return (
      removed: movieIds.where((id) => id != 3).toSet(),
      skipped: movieIds.where((id) => id == 3).toSet()
    );
  }
}

Future<(ActionAuth, WatchlistController)> openClear(
    WidgetTester tester, WatchlistDataService data, int count) async {
  final auth = ActionAuth();
  final viewer = auth.current.id;

  final analytics = ActionAnalytics();
  auth.current = auth.current.copyWith(movieWatchlist: [
    for (var i = 1; i <= count + 1; i++)
      WatchlistMovie(id: '$i', userId: viewer, movieId: i)
  ], watchedMovies: [
    for (var i = 1; i <= count; i++)
      WatchedMovie(id: '$i', userId: viewer, movieId: i)
  ], watchedShows: const [], showWatchlist: const []);
  final controller =
      WatchlistController(auth: auth, service: data, scheduleAfterFrame: (_) {})
        ..loadWatchlist();
  auth.addListener(controller.onUserChanged);
  addTearDown(() {
    controller.dispose();
    auth.dispose();
    analytics.dispose();
  });
  await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
      ],
      child: MaterialApp(
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () => WatchlistActionFlow(
                              context: context,
                              watchlist: controller,
                              service: data)
                          .clearWatchedMovies(),
                      child: const Text('Clear')))))));
  await tester.tap(find.text('Clear'));
  await tester.pumpAndSettle();
  return (auth, controller);
}

void main() {
  testWidgets('Add title saves a show and preserves previously saved shows',
      (tester) async {
    final auth = ShowAuth();
    final data = AddShowData();
    final analytics = ActionAnalytics();
    final library = WatchlistController(
        auth: auth, service: data, scheduleAfterFrame: (_) {})
      ..loadWatchlist();
    auth.addListener(library.onUserChanged);
    addTearDown(() {
      library.dispose();
      auth.dispose();
      analytics.dispose();
    });
    await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
        ],
        child: MaterialApp(
            home: Scaffold(
                body: Builder(
                    builder: (context) => TextButton(
                        onPressed: WatchlistActionFlow(
                                context: context,
                                watchlist: library,
                                service: data)
                            .addMovie,
                        child: const Text('Add title')))))));
    await tester.tap(find.text('Add title'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Bear');
    await tester.pump(const Duration(milliseconds: 360));
    await tester.pumpAndSettle();
    await tester.tap(find.text('The Bear'));
    await tester.pumpAndSettle();
    expect(data.saves, [('viewer', 1)]);
    expect(library.allShowWatchlist.map((e) => e.title),
        unorderedEquals(['The Bear', 'Alien: Earth']));
    expect(library.allWatchlist, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'clearing 300 watched films sends 12 confirmed batches and preserves history',
      (tester) async {
    final requests = <http.Request>[];
    final pages = <List<int>>[];
    useApiFixture(MockClient((request) async {
      requests.add(request);
      final ids = (jsonDecode(request.body)['movieIds'] as List).cast<int>();
      pages.add(ids);
      return http.Response(
          jsonEncode({'removedMovieIds': ids, 'skippedMovieIds': []}), 200,
          headers: {'content-type': 'application/json'});
    }));
    final (auth, controller) =
        await openClear(tester, const WatchlistDataService(), 300);
    expect(requests, isEmpty);
    await tester.tap(find.text('Clear watched'));
    await tester.pumpAndSettle();
    expect(requests, hasLength(12));
    expect(requests.map((r) => r.method), everyElement('POST'));
    expect(requests.map((r) => r.url.path),
        everyElement('/users/me/watchlist/clear-watched'));
    expect(pages.map((page) => page.length), List.filled(12, 25));
    expect(pages.expand((page) => page), List.generate(300, (i) => i + 1));
    expect(controller.movieIds, {301});
    expect(auth.current.movieWatchlist!.single.movieId, 301);
    expect(auth.current.watchedMovies, hasLength(300));
    expect(auth.updates, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final switchUser in [false, true]) {
    testWidgets(
        switchUser
            ? 'clear watched stops after switching accounts'
            : 'clear watched bounds requests and keeps failures, unwatched titles and history',
        (tester) async {
      final data = ClearData();
      final (auth, controller) = await openClear(tester, data, 51);
      expect(data.calls, isEmpty);
      await tester.tap(find.text('Clear watched'));
      await tester.pumpAndSettle();
      expect(data.calls.single, List.generate(25, (i) => i + 1));
      if (switchUser) {
        auth.current = auth.current.copyWith(id: 'different-owner');
        auth.notifyOnly();
      }
      data.gate.complete();
      await tester.pumpAndSettle();
      if (switchUser) {
        expect(data.calls.single, List.generate(25, (i) => i + 1));
        expect(auth.updates, 0);
        expect(data.refreshes, 0);
      } else {
        expect(data.refreshes, 1);
        expect(data.calls.map((batch) => batch.length), [25, 25, 1]);
        expect(
            data.calls.expand((page) => page), List.generate(51, (i) => i + 1));
        expect(auth.updates, 1);
        final retained = [3, for (var i = 26; i <= 50; i++) i, 52];
        expect(auth.current.movieWatchlist!.map((e) => e.movieId), retained);
        expect(controller.movieIds, retained.toSet());
        expect(controller.user!.watchedMovies!.map((w) => w.movieId),
            isNot(contains(3)));
        expect(auth.current.watchedMovies, hasLength(51));
        expect(find.textContaining('Skipped 1'), findsOneWidget);
        expect(find.textContaining('Couldn’t remove 25'), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final failsFirst in [false, true]) {
    testWidgets(
        failsFirst
            ? 'failed show removal retains the title and Retry persists removal'
            : 'show removal updates saved state and the visible library',
        (tester) async {
      final auth = ShowAuth();
      final data = ShowData()..fail = failsFirst;
      final controller = WatchlistController(
          auth: auth, service: data, scheduleAfterFrame: (_) {})
        ..loadWatchlist();
      addTearDown(() {
        controller.dispose();
        auth.dispose();
      });
      final show = controller.allShowWatchlist.single;
      await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
            home: Scaffold(
                body: Builder(
          builder: (context) => ListenableBuilder(
              listenable: controller,
              builder: (_, __) => Column(
                    children: [
                      for (final entry in controller.allShowWatchlist)
                        Text(entry.title),
                      TextButton(
                          onPressed: () => WatchlistActionFlow(
                                  context: context,
                                  watchlist: controller,
                                  service: data)
                              .removeShow(show),
                          child: const Text('Remove show')),
                    ],
                  )),
        ))),
      ));
      await tester.tap(find.text('Remove show'));
      await tester.pumpAndSettle();
      if (failsFirst) {
        expect(controller.allShowWatchlist.single.title, 'Alien: Earth');
        expect(auth.savedShows, hasLength(1));
        expect(
            find.text('Couldn’t remove show from watchlist'), findsOneWidget);
        data.fail = false;
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
      }
      expect(auth.savedShows, isEmpty);
      expect(controller.allShowWatchlist, isEmpty);
      expect(find.text('Alien: Earth'), findsNothing);
      expect(find.text('Alien: Earth removed from watchlist'), findsOneWidget);
      expect(data.calls, List.filled(failsFirst ? 2 : 1, ('viewer', 124958)));
    });
  }
}
