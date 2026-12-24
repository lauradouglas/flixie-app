import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/features/watchlist/data/watchlist_data_service.dart';
import 'package:flixie_app/features/watchlist/models/watchlist_snapshot.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watchlist_controller.dart';
import 'package:flixie_app/features/watchlist/presentation/watchlist_action_flow.dart';
import 'package:flixie_app/models/favorite_movie.dart';
import 'package:flixie_app/models/watched_movie.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../movies/movie_detail_action_flow_test.dart' show ActionAnalytics;
import 'watchlist_loading_test.dart' show OpeningAuth, account, savedTitles;

class ActionAuth extends OpeningAuth {
  int libraryReads = 0, updates = 0;
  @override
  Future<bool> ensureLibraryLoaded() async {
    libraryReads++;
    throw StateError("Favouriting must not load the library");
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
    updates++;
    current = current.copyWith(
        watchedMovies: watchedMovies,
        watchedShows: watchedShows,
        movieWatchlist: movieWatchlist,
        showWatchlist: showWatchlist,
        favoriteMovies: favoriteMovies,
        favoriteShows: favoriteShows,
        favoritePeople: favoritePeople);
    notifyListeners();
  }

  @override
  void markActivityChanged() {
    activityVersion++;
    notifyListeners();
  }
}

class ActionData extends WatchlistDataService {
  bool removed = false;
  Completer<void>? removalGate;
  int favouriteWrites = 0, favouriteReads = 0;
  final favourites = Completer<List<FavoriteMovie>>();
  @override
  Future<List<FavoriteMovie>> movieFavourites(String owner) {
    favouriteReads++;
    return favourites.future;
  }

  @override
  Future<WatchlistSnapshot> getSavedTitles(String owner,
      {required bool Function() current}) async {
    final data = savedTitles(empty: removed || owner != account.id);
    final rows = data['movieWatchlistWithWatchedStatus'] as List;
    if (owner == account.id) {
      rows.add({
        'id': 'spider-save',
        'movieId': 557,
        'watched': false,
        'userId': owner,
        'movie': {'id': 557, 'title': 'Spider-Man'}
      });
    }
    return WatchlistSnapshot.fromJson(data, owner);
  }

  @override
  Future<WatchlistMovie> removeFromWatchlist(String owner, int id) async {
    await removalGate?.future;
    removed = true;
    return WatchlistMovie(
        id: 'alien-save', userId: owner, movieId: id, removed: true);
  }

  @override
  Future<FavoriteMovie> addToFavorites(String owner, int id) async {
    favouriteWrites++;
    return FavoriteMovie(id: 'new-favourite', userId: owner, movieId: id);
  }
}

void main() {
  Future<(ActionAuth, ActionData, WatchlistController)> mount(
      WidgetTester tester, String action) async {
    final auth = ActionAuth(),
        data = ActionData(),
        analytics = ActionAnalytics();
    final controller = WatchlistController(
        auth: auth, service: data, scheduleAfterFrame: (_) {});
    auth.addListener(controller.onUserChanged);
    controller.loadWatchlist();
    await tester.pump();
    addTearDown(() {
      auth.removeListener(controller.onUserChanged);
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
                    builder: (context) => Column(children: [
                          const Text('Saved titles remain visible'),
                          TextButton(
                              onPressed: () {
                                final item = controller.allWatchlist
                                    .firstWhere((m) => m.movieId == 348);
                                final flow = WatchlistActionFlow(
                                    context: context,
                                    watchlist: controller,
                                    service: data);
                                if (action == 'remove') {
                                  unawaited(flow.removeMovie(item));
                                } else {
                                  unawaited(flow.addToFavourites(item));
                                }
                              },
                              child: Text(action)),
                        ]))))));
    return (auth, data, controller);
  }

  testWidgets(
      'removal preserves other saved films without publishing an incomplete diary',
      (tester) async {
    final (auth, _, controller) = await mount(tester, 'remove');
    await tester.tap(find.text('remove'));
    await tester.pumpAndSettle();
    expect(auth.dbUser.movieWatchlist!.map((m) => m.movieId), [557]);
    expect(controller.allWatchlist.map((m) => m.movieId), [557]);
    expect(auth.dbUser.watchedMovies, isNull);
    expect(auth.dbUser.favoriteMovies, isNull);
    expect(auth.libraryReads, 0);
    expect(find.text('Did you watch it?'), findsNothing,
        reason:
            'Use the narrow watched flag even while the full diary is pending');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'favourite action waits locally and preserves existing favourites',
      (tester) async {
    final (auth, data, _) = await mount(tester, 'favourite');
    await tester.tap(find.text('favourite'));
    await tester.pump();
    expect(auth.libraryReads, 0);
    expect(data.favouriteReads, 1);
    expect(data.favouriteWrites, 0);
    expect(find.text('Saved titles remain visible'), findsOneWidget);
    data.favourites.complete([
      FavoriteMovie(id: 'existing-spider', userId: account.id, movieId: 557)
    ]);
    await tester.pumpAndSettle();
    expect(data.favouriteWrites, 1);
    expect(auth.dbUser.favoriteMovies!.map((f) => f.movieId), [557, 348]);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('late removal cannot change another account’s saved titles',
      (tester) async {
    final (auth, data, controller) = await mount(tester, 'remove');
    data.removalGate = Completer<void>();
    await tester.tap(find.text('remove'));
    await tester.pump();
    auth.current = account.copyWith(id: 'other-owner');
    auth.notifyOnly();
    data.removalGate!.complete();
    await tester.pumpAndSettle();
    expect(auth.updates, 0);
    expect(auth.dbUser.movieWatchlist, isNull);
    expect(controller.allWatchlist, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
