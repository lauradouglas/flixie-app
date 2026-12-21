import 'home_availability_fixture.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/features/home/data/home_watchlist_data_service.dart';
import 'package:flixie_app/features/home/models/home_watchlist_pick.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/watchlist/data/watch_soon_service.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flixie_app/models/watch_provider.dart';

const guideAlien = WatchlistMovieDetails(id: 348, title: 'Alien');
User guideUser(String id) => User(
        id: id,
        username: 'Casey',
        email: '',
        iconColorId: 0,
        completedSetup: true,
        darkMode: true,
        movieWatchlist: [
          WatchlistMovie(
              id: 'saved-alien',
              userId: id,
              movieId: 348,
              createdAt: '2026-11-10T18:00:00Z',
              movie: guideAlien)
        ]);

class GuidanceAuth extends ChangeNotifier implements AuthProvider {
  @override
  Map<int, List<WatchProvider>> get cachedWatchProvidersByMovieId => {};
  @override
  Set<int> get cachedUserWatchProviderIds => {1};
  User? account = guideUser('fictional-casey');
  @override
  User? get dbUser => account;
  void select(User? value) {
    account = value;
    notifyListeners();
  }

  @override
  int activityVersion = 0;
  @override
  void markActivityChanged() {
    activityVersion++;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class GuidanceSoonService extends WatchSoonService {
  List<WatchlistMovieDetails> rows = [];
  int writes = 0;
  bool fail = false;
  @override
  Future<List<WatchlistMovieDetails>> load() async => [...rows];
  @override
  Future<void> set(int id, bool enabled) async {
    writes++;
    if (fail) throw StateError('Fictional offline service');
    rows = enabled ? [guideAlien] : [];
  }
}

class GuidanceWatchlistService extends FixtureAvailability {
  @override
  Future<HomeWatchlistEvidence> evidence(int id, String region) async =>
      HomeWatchlistEvidence(offers: [
        WatchProvider.fromJson({
          'id': 1,
          'providerName': 'Fixture player',
          'availabilityType': 'free'
        })
      ], releases: const []);
}

Widget guidanceApp(
        {required GuidanceAuth auth,
        required GoRouter router,
        WatchSoonController? soon,
        double textScale = 1}) =>
    MultiProvider(
        providers: [
          Provider<HomeWatchlistDataService>(
              create: (_) => GuidanceWatchlistService()),
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          if (soon != null)
            ChangeNotifierProvider<WatchSoonController>.value(value: soon)
        ],
        child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.darkTheme,
            routerConfig: router,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(textScale)),
                child: child!)));
