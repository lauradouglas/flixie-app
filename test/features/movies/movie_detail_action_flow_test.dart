import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/analytics/analytics_consent.dart';
import '../../core/analytics/acquisition_attribution_test.dart'
    show Backend, Consent;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/storage/account_guidance_store.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/presentation/controllers/movie_detail_controller.dart';
import 'package:flixie_app/features/movies/presentation/movie_detail_action_flow.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watchlist_actions_controller.dart';
import 'package:flixie_app/models/favorite_movie.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import '../../support/api_fixture.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watched_movie.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../movie_detail_loading_test.dart' show DelayedMovies;

class ActionAuth extends ChangeNotifier implements AuthProvider {
  User? account;
  @override
  User? get dbUser => account;
  @override
  int activityVersion = 0;
  @override
  void markActivityChanged() {
    activityVersion++;
  }

  @override
  void updateUserList(
      {List<WatchedMovie>? watchedMovies,
      List<dynamic>? watchedShows,
      List<WatchlistMovie>? movieWatchlist,
      List<dynamic>? showWatchlist,
      List<FavoriteMovie>? favoriteMovies,
      List<dynamic>? favoriteShows,
      List<dynamic>? favoritePeople}) {
    account = account!.copyWith(
        movieWatchlist: movieWatchlist ?? account!.movieWatchlist,
        showWatchlist: showWatchlist ?? account!.showWatchlist,
        favoriteMovies: favoriteMovies ?? account!.favoriteMovies);
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class ActionAnalytics extends ChangeNotifier implements AnalyticsController {
  @override
  bool get isEnabled => false;
  @override
  Map<String, Object> signupAttribution({String? entryPoint, String? action}) =>
      {
        'signup_entry_point': entryPoint ?? 'unknown',
        'signup_action': action ?? 'unknown',
      };
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class ActionData extends WatchlistActionsController {
  bool fail = false;
  int watchlistSaves = 0;
  Completer<WatchlistMovie>? gate;
  @override
  Future<WatchlistMovie> addToWatchlist(String userId, int movieId) async {
    watchlistSaves++;
    if (fail) throw StateError('Fixture unavailable');
    if (gate != null) return gate!.future;
    return WatchlistMovie(id: 'saved', userId: userId, movieId: movieId);
  }

  @override
  Future<FavoriteMovie> addToFavorites(String userId, int movieId) async =>
      FavoriteMovie(id: 'favourite', userId: userId, movieId: movieId);
  @override
  Future<void> removeFromFavorites(String userId, int movieId) async {}
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AccountGuidanceStore.resetSession();
  });
  Future<(ActionAuth, MovieDetailController, ActionData)> fixture() async {
    final auth = ActionAuth();
    final service = DelayedMovies();
    service.core[1] = Completer<Movie>()
      ..complete(const Movie(id: 1, title: 'The Odyssey'));
    service.reviews.complete([]);
    service.providers.complete([]);
    final actions = ActionData();
    final controller =
        MovieDetailController(auth: auth, service: service, actions: actions);
    await controller.load('1');
    auth.account = const User(
        id: 'fictional-viewer',
        username: 'Fixture',
        email: '',
        iconColorId: 0,
        completedSetup: false,
        darkMode: true,
        favoriteMovies: [],
        movieWatchlist: []);
    addTearDown(() {
      controller.dispose();
      auth.dispose();
    });
    return (auth, controller, actions);
  }

  Widget app(ActionAuth auth, MovieDetailController data,
          {AnalyticsController? analytics}) =>
      MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            Provider<MovieService>.value(value: data.service),
            if (analytics != null)
              ChangeNotifierProvider<AnalyticsController>.value(
                  value: analytics)
            else
              ChangeNotifierProvider<AnalyticsController>(
                  create: (_) => ActionAnalytics()),
          ],
          child: MaterialApp(
              home: Scaffold(
                  body: Builder(
                      builder: (context) => ListenableBuilder(
                          listenable: data,
                          builder: (_, __) => Column(children: [
                                Text(data.inWatchlist
                                    ? 'Saved title'
                                    : 'Unsaved title'),
                                Text(data.isFavorite
                                    ? 'Favourite title'
                                    : 'Not favourite'),
                                TextButton(
                                    onPressed: () => MovieDetailActionFlow(
                                            context: context, data: data)
                                        .showLogWatchSheet(),
                                    child: const Text('Log title')),
                                TextButton(
                                    onPressed: () => MovieDetailActionFlow(
                                            context: context, data: data)
                                        .showRatingSheet(),
                                    child: const Text('Rate title')),
                                TextButton(
                                    onPressed: () => MovieDetailActionFlow(
                                            context: context, data: data)
                                        .toggleWatchlist(offerUndo: false),
                                    child: const Text('Save title')),
                                TextButton(
                                    onPressed: () => MovieDetailActionFlow(
                                            context: context, data: data)
                                        .toggleFavorite(offerUndo: false),
                                    child: const Text('Toggle favourite')),
                              ]))))));

  testWidgets(
      'logging a rewatch uses one history read for the refreshed detail and reflection',
      (tester) async {
    final (auth, data, _) = await fixture();
    data.movie =
        const Movie(id: 1, title: 'The Odyssey', releaseDate: '2026-01-01');
    var historyReads = 0;
    final saved = {
      'id': 'second',
      'userId': 'fictional-viewer',
      'movieId': 1,
      'watchedAt': '2026-11-15',
      'removed': false
    };
    useApiFixture(MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/movie/1/watches')) {
        historyReads++;
        return http.Response(
            jsonEncode([
              saved,
              {...saved, 'id': 'first', 'watchedAt': '2026-08-12'}
            ]),
            200);
      }
      if (path.endsWith('/log-watch') || path.endsWith('/movie/watched/1')) {
        return http.Response(jsonEncode(saved), 200);
      }
      if (path == '/groups/home/watch-plans') {
        return http.Response('{"groups":[]}', 200);
      }
      if (path.startsWith('/friends/')) {
        return http.Response('{"friendships":[]}', 200);
      }
      return http.Response('[]', 200);
    }));
    await tester.pumpWidget(app(auth, data));
    await tester.tap(find.text('Log title'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save watch'));
    await tester.tap(find.text('Save watch'));
    await tester.pumpAndSettle();
    expect(
        data.movieWatchHistory.map((entry) => entry.id), ['second', 'first']);
    expect(find.text('Skip reflection'), findsOneWidget);
    expect(historyReads, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'rating preference reports only a successful save, including retry',
      (tester) async {
    final (auth, data, _) = await fixture();
    final backend = Backend();
    final analytics = AnalyticsController(
        backend: backend, consentStore: Consent(AnalyticsConsent.accepted));
    await analytics.initialize();
    addTearDown(analytics.dispose);
    var fail = true;
    final bodies = <Map<String, dynamic>>[];
    ApiClient.useClientForTesting(MockClient((request) async {
      if (request.url.path == '/movies/1/add/rating') {
        bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response(
            fail ? '{}' : '{"rating":8,"recommended":false}', fail ? 500 : 200,
            headers: {'content-type': 'application/json'});
      }
      return http.Response('{}', 200,
          headers: {'content-type': 'application/json'});
    }));
    addTearDown(() => ApiClient.useClientForTesting(null));
    await tester.pumpWidget(app(auth, data, analytics: analytics));
    await tester.tap(find.text('Rate title'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('8'));
    await tester.tap(find.text('No'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save rating'));
    await tester.tap(find.text('Save rating'));
    await tester.pumpAndSettle();
    expect(
        find.text('Your rating couldn’t be saved. Try again.'), findsOneWidget);
    expect(backend.events, isEmpty);
    fail = false;
    await tester.tap(find.text('Save rating'));
    await tester.pumpAndSettle();
    expect(bodies, hasLength(2));
    expect(bodies.last['recommended'], false);
    expect(backend.events.map((e) => e.name),
        ['rating_added', 'recommendation_given']);
    expect(backend.events.last.properties!['recommendation_choice'], 'avoid');
    expect(backend.events.last.properties, isNot(contains('content_id')));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
      'new bookmark saves before setup and only confirms after persistence',
      (tester) async {
    final (auth, data, actions) = await fixture();
    GuestAccess.bookmarkSetupPath = '/movies/1';
    addTearDown(GuestAccess.clear);
    actions.gate = Completer<WatchlistMovie>();
    await tester.pumpWidget(app(auth, data));
    await tester.tap(find.text('Save title'));
    await tester.pump();
    expect(find.text('The Odyssey is on your watchlist'), findsNothing);
    expect(auth.dbUser!.movieWatchlist, isEmpty);
    actions.gate!.complete(
        WatchlistMovie(id: 'saved', userId: auth.dbUser!.id, movieId: 1));
    await tester.pumpAndSettle();
    expect(auth.dbUser!.movieWatchlist!.single.movieId, 1);
    expect(auth.dbUser!.completedSetup, isFalse);
    expect(find.text('The Odyssey is on your watchlist'), findsOneWidget);
    expect(find.text('Set up Flixie'), findsOneWidget);
    expect(actions.watchlistSaves, 1);
  });
  testWidgets('failed save preserves library and Retry commits the title',
      (tester) async {
    final (auth, data, actions) = await fixture();
    actions.fail = true;
    await tester.pumpWidget(app(auth, data));
    await tester.tap(find.text('Save title'));
    await tester.pumpAndSettle();
    expect(data.inWatchlist, false);
    expect(auth.dbUser!.movieWatchlist, isEmpty);
    expect(data.currentlyUpdating, isNull);
    actions.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Saved title'), findsOneWidget);
    expect(auth.dbUser!.movieWatchlist!.single.movieId, 1);
    expect(actions.watchlistSaves, 2);
  });
  testWidgets('favourite save and removal update persisted local membership',
      (tester) async {
    final (auth, data, _) = await fixture();
    await tester.pumpWidget(app(auth, data));
    await tester.tap(find.text('Toggle favourite'));
    await tester.pumpAndSettle();
    expect(data.isFavorite, true);
    expect(auth.dbUser!.favoriteMovies!.single.movieId, 1);
    await tester.tap(find.text('Toggle favourite'));
    await tester.pumpAndSettle();
    expect(data.isFavorite, false);
    expect(auth.dbUser!.favoriteMovies, isEmpty);
  });
  testWidgets(
      'first-save guidance is claimed only after a successful retry commits',
      (tester) async {
    final (auth, data, actions) = await fixture();
    auth.account = auth.account!.copyWith(completedSetup: true);
    actions.fail = true;
    await tester.pumpWidget(app(auth, data));
    await tester.tap(find.text('Save title'));
    await tester.pumpAndSettle();
    expect(find.text('The Odyssey is in your watchlist'), findsNothing);
    actions.fail = false;
    actions.gate = Completer<WatchlistMovie>();
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(find.text('The Odyssey is in your watchlist'), findsNothing);
    expect(auth.dbUser!.movieWatchlist, isEmpty);
    actions.gate!.complete(
        WatchlistMovie(id: 'confirmed', userId: auth.dbUser!.id, movieId: 1));
    await tester.pumpAndSettle();
    expect(auth.dbUser!.movieWatchlist!.single.movieId, 1);
    expect(find.text('The Odyssey is in your watchlist'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(actions.watchlistSaves, 2);
  });
  testWidgets('late previous viewer save cannot publish into the new viewer',
      (tester) async {
    final (auth, data, actions) = await fixture();
    actions.gate = Completer<WatchlistMovie>();
    await tester.pumpWidget(app(auth, data));
    await tester.tap(find.text('Save title'));
    await tester.pump();
    auth.account = auth.account!.copyWith(id: 'another-fictional-viewer');
    actions.gate!.complete(const WatchlistMovie(
        id: 'saved', userId: 'fictional-viewer', movieId: 1));
    await tester.pumpAndSettle();
    expect(data.inWatchlist, false);
    expect(auth.dbUser!.movieWatchlist, isEmpty);
    expect(find.text('Added to watchlist'), findsNothing);
  });
}
