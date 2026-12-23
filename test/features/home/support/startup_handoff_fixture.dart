import '../../../support/home_availability_fixture.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/startup_projection.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/guest/data/first_open_store.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/home/data/recommendation_service.dart';
import 'package:flixie_app/features/home/data/trending_service.dart';
import 'package:flixie_app/features/home/data/continue_watching_store.dart';
import 'package:flixie_app/features/home/data/home_watchlist_data_service.dart';
import 'package:flixie_app/features/home/models/home_watchlist_pick.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/features/home/presentation/pages/home_screen.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/l10n/localization.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../../auth_recovery_test.dart' show profile, libraryProfile;
import '../../../home_startup_recovery_test.dart' show Session;
import '../../guest/guest_router_test.dart' show GuestReferrals;
import '../../movies/movie_detail_action_flow_test.dart' show ActionAnalytics;

/// Production router/auth/Home with fictional identity, held requests and local
/// bundled poster art. No Firebase initialization, database or external API.
class StartupHandoffFixture {
  final session = Session();
  final profileGate = Completer<User>();
  final libraryGate = Completer<User>();
  final trendingGate = Completer<http.Response>();
  final plansGate = Completer<void>();
  Completer<void>? recommendationsGate;
  Completer<void>? watchSoonGate;
  final analytics = ActionAnalytics();
  final cache = WatchRequestCache();
  final soon = WatchSoonController();
  late final AuthProvider auth;
  late final GoRouter router;
  late final http.Client _client;
  HttpServer? _artwork;
  int libraryReads = 0;
  FutureOr<http.Response?> Function(http.Request)? handleRequest;
  HomeWatchlistDataService? availability;
  User Function(User)? latestLibrary;
  bool failTrending = false;
  bool personalisedPicks = false;
  bool hasWatchSoon = true;
  List<Map<String, dynamic>> continuingShows = const [];
  List<Map<String, dynamic>> diaryEntries = const [];
  List<Map<String, dynamic>>? recommendationPicks;
  final hiddenRecommendations = <int>{};
  final hiddenShowRecommendations = <int>{};
  bool allowShowSaves = false;
  final _savedShowIds = <int>{};
  Map<String, dynamic>? showDetails;
  Map<String, dynamic>? seasonRatings;
  Map<String, dynamic>? overallShowRating;
  List<Map<String, dynamic>> friendInteractions = const [];
  final requests = <http.Request>[];
  final options = ValueNotifier((light: false, reduced: false, scale: 1.0));

  int? get artworkPort => _artwork?.port;
  String? poster(String name) =>
      _artwork == null ? null : 'http://127.0.0.1:${_artwork!.port}/$name';
  List<Map<String, dynamic>> get films => [
        {
          'id': 348,
          'title': 'Alien',
          'mediaType': 'MOVIE',
          'poster': poster('alien'),
          'posterPath': poster('alien'),
          'releaseDate': '1979-05-25',
          'overview':
              'A distress call leads a deep-space crew into the unknown.'
        },
        {
          'id': 666277,
          'title': 'Past Lives',
          'mediaType': 'MOVIE',
          'poster': poster('past-lives'),
          'posterPath': poster('past-lives')
        },
        {
          'id': 120467,
          'title': 'The Grand Budapest Hotel',
          'mediaType': 'MOVIE',
          'poster': poster('grand-budapest'),
          'posterPath': poster('grand-budapest')
        },
        {
          'id': 965150,
          'title': 'Aftersun',
          'mediaType': 'MOVIE',
          'poster': poster('aftersun'),
          'posterPath': poster('aftersun')
        },
      ];
  http.Response response(Object data, [int status = 200]) =>
      http.Response(jsonEncode(data), status,
          headers: {'content-type': 'application/json; charset=utf-8'});

  Future<void> install({bool artworkServer = false}) async {
    SharedPreferences.setMockInitialValues(
        {FirstOpenStore.welcomeSeenKey: true});
    GuestAccess.clear();
    HomeScreen.clearSessionSnapshotForTesting();
    TrendingService.clearSessionCacheForTesting();
    RecommendationService.invalidateCache();
    if (artworkServer) await _startArtwork();
    auth = AuthProvider(session, MovieService(),
        prefetchAfterAuth: false,
        startupProfileLoader: (_) => profileGate.future,
        profileLoader: (_) async {
          libraryReads++;
          final saved = await libraryGate.future;
          final user = latestLibrary?.call(saved) ?? saved;
          return allowShowSaves
              ? user.copyWith(showWatchlist: [
                  for (final id in _savedShowIds)
                    {'showId': id, 'removed': false}
                ])
              : user;
        },
        termsStatusLoader: () async => true);
    router = buildRouter(auth, analytics, GuestReferrals());
    _client = MockClient((request) async {
      requests.add(request);
      if (handleRequest != null) {
        final handled = await handleRequest!(request);
        if (handled != null) return handled;
      }
      final path = request.url.path;
      if (personalisedPicks && path.endsWith('/not-interested')) {
        final id = int.parse(path.split('/')[4]);
        final hidden = path.contains('/shows/')
            ? hiddenShowRecommendations
            : hiddenRecommendations;
        if (request.method == 'POST') hidden.add(id);
        if (request.method == 'DELETE') hidden.remove(id);
        return response({});
      }
      if (allowShowSaves && path.contains('/show/watchlist/')) {
        final id = int.parse(path.split('/').last);
        if (request.method == 'POST') _savedShowIds.add(id);
        if (request.method == 'DELETE') _savedShowIds.remove(id);
        return response({});
      }
      if (request.method == 'GET' && path.endsWith('/watchlists')) {
        return response({
          'movieWatchlistWithWatchedStatus':
              (latestLibrary?.call(auth.dbUser!).movieWatchlist ??
                          auth.dbUser?.displayMovies)
                      ?.map((item) => {'movieId': item.movieId})
                      .toList() ??
                  [],
          'showWatchlistWithWatchedStatus': auth.dbUser?.displayShows ?? [],
        });
      }
      if (showDetails != null && path == '/shows/id/${showDetails!['id']}') {
        return response(showDetails!);
      }
      if (showDetails != null &&
          path == '/shows/${showDetails!['id']}/season-ratings/1/reminder') {
        final seasons = showDetails!['seasons'] as List;
        final episodes = seasons.first['episodes'] as List;
        return response({
          'showId': showDetails!['id'],
          'seasonNumber': 1,
          'showTitle': showDetails!['title'],
          'eligible': episodes.every(
                  (episode) => episode['userState']['watched'] == true) &&
              (seasonRatings?['seasons'] as List?)?.first['userRating'] == null,
        });
      }
      if (showDetails != null && path.endsWith('/season-ratings')) {
        return response(
            seasonRatings ?? {'showId': showDetails!['id'], 'seasons': []});
      }
      if (overallShowRating != null &&
          path == '/shows/${showDetails?['id']}/user/rating') {
        return response(overallShowRating!);
      }
      if (request.method != 'GET') {
        throw StateError('Startup fixture forbids account writes');
      }
      if (personalisedPicks && path.endsWith('/recommendations')) {
        await recommendationsGate?.future;
        return response((recommendationPicks ?? films)
            .where((m) => !(m['mediaType'] == 'show'
                    ? hiddenShowRecommendations
                    : hiddenRecommendations)
                .contains(m['id']))
            .toList());
      }
      if (path.endsWith('/interactions/movie/348')) {
        return response(friendInteractions);
      }
      if (path.contains('/trending/')) {
        if (failTrending) return response({'error': 'Fixture offline'}, 503);
        return trendingGate.future;
      }
      if (path == '/watch-plans') {
        await plansGate.future;
        return response({'plans': [], 'nextCursor': null});
      }
      if (path == '/groups/home/watch-plans') {
        await plansGate.future;
        return response({'groups': []});
      }
      if (path == '/users/me/watch-soon') {
        await watchSoonGate?.future;
        return response({
          'items': [
            if (hasWatchSoon)
              {
                'movie': {
                  'id': 348,
                  'title': 'Alien',
                  'posterPath': poster('alien')
                }
              }
          ]
        });
      }
      if (path.endsWith('/shows/continue-watching')) {
        return response(continuingShows);
      }
      if (path == '/search') {
        return response(
            {'page': 1, 'totalPages': 0, 'totalResults': 0, 'results': []});
      }
      if (path.endsWith('/movie/watches')) return response(diaryEntries);
      if (path.contains('/diary')) {
        return response({'items': [], 'nextCursor': null});
      }
      if (path == '/community/activity') {
        return response({'items': [], 'nextCursor': null});
      }
      if (path.contains('/ratings-settings')) {
        return response({'hiddenMovieIds': []});
      }
      return response([]);
    });
    ApiClient.useClientForTesting(_client);
  }

  void resolveSession() {
    if (!profileGate.isCompleted) {
      final viewer = profile(session.identity.uid).copyWith(username: 'Casey');
      final titles = latestLibrary?.call(viewer).movieWatchlist ??
          [
            WatchlistMovie(
                id: 'fictional-alien-save',
                userId: viewer.id,
                movieId: 348,
                movie: WatchlistMovieDetails(
                    id: 348, title: 'Alien', posterPath: poster('alien'))),
          ];
      profileGate
          .complete(viewer.copyWith(previewMovies: titles.take(25).toList()));
    }
    session.events.add(session.identity);
  }

  void releaseLibrary() {
    if (libraryGate.isCompleted) return;
    libraryGate.complete(libraryProfile(session.identity.uid)
        .copyWith(username: 'Casey', movieWatchlist: [
      WatchlistMovie(
          id: 'fictional-alien-save',
          userId: session.identity.uid,
          movieId: 348,
          movie: WatchlistMovieDetails(
              id: 348, title: 'Alien', posterPath: poster('alien')))
    ]));
  }

  void releaseTrending() {
    if (!trendingGate.isCompleted) trendingGate.complete(response(films));
  }

  void releasePlans() {
    if (!plansGate.isCompleted) plansGate.complete();
  }

  Widget app(
          {bool? light,
          bool? reduced,
          double? textScale,
          bool projection = false}) =>
      MultiProvider(
          providers: [
            Provider<HomeWatchlistDataService>(
                create: (_) => availability ?? _StartupHomeOffers()),
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            // Keep the serialized read/write queue inside this simulated launch.
            Provider<ContinueWatchingStore>(
                create: (_) => ContinueWatchingStore()),
            ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
            ChangeNotifierProvider<WatchRequestCache>.value(value: cache),
            ChangeNotifierProxyProvider<AuthProvider, WatchSoonController>(
                create: (_) => soon,
                update: (_, a, c) => (c ?? soon)
                  ..syncUser(
                      a.dbUser?.id, a.revisionFor(ActivityArea.watchlist),
                      savedFilmIds: a.dbUser?.hasLibrarySnapshot == true
                          ? a.dbUser!.movieWatchlist
                              ?.where((item) => item.removed != true)
                              .map((item) => item.movieId)
                              .toSet()
                          : null)),
          ],
          child: ValueListenableBuilder(
            valueListenable: options,
            builder: (context, preview, _) => MaterialApp.router(
              debugShowCheckedModeBanner: false,
              theme: (light ?? preview.light)
                  ? AppTheme.lightTheme
                  : AppTheme.darkTheme,
              themeAnimationDuration: Duration.zero,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                      disableAnimations: reduced ?? preview.reduced,
                      textScaler:
                          TextScaler.linear(textScale ?? preview.scale)),
                  child: projection
                      ? Selector<AuthProvider, bool>(
                          selector: (_, auth) => auth.recoveryError != null,
                          builder: (_, error, __) => StartupProjectionGate(
                              router: router, interrupt: error, child: child!))
                      : child!),
            ),
          ));

  Future<void> _startArtwork() async {
    final bytes = <String, ByteData>{};
    for (final entry in {
      'alien': 'assets/images/why-flixie-alien.jpg',
      'past-lives': 'assets/images/welcome/past-lives.jpg',
      'grand-budapest': 'assets/images/welcome/grand-budapest-hotel.jpg',
      'aftersun': 'assets/images/welcome/aftersun.png',
    }.entries) {
      bytes['/${entry.key}'] = await rootBundle.load(entry.value);
    }
    _artwork = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _artwork!.listen((request) async {
      if (request.method == 'POST' &&
          request.uri.path.startsWith('/control/')) {
        switch (request.uri.path) {
          case '/control/session':
            resolveSession();
          case '/control/library':
            releaseLibrary();
          case '/control/trending':
            releaseTrending();
          case '/control/plans':
            releasePlans();
          case '/control/light':
            options.value = (
              light: true,
              reduced: options.value.reduced,
              scale: options.value.scale
            );
          case '/control/dark':
            options.value = (
              light: false,
              reduced: options.value.reduced,
              scale: options.value.scale
            );
          case '/control/reduced':
            options.value = (
              light: options.value.light,
              reduced: true,
              scale: options.value.scale
            );
          case '/control/text-large':
            options.value = (
              light: options.value.light,
              reduced: options.value.reduced,
              scale: 2.0
            );
        }
        request.response.write('ok');
      } else if (bytes[request.uri.path] case final data?) {
        request.response.headers.contentType = ContentType(
            'image', request.uri.path == '/aftersun' ? 'png' : 'jpeg');
        request.response.add(data.buffer.asUint8List());
      } else {
        request.response.statusCode = 404;
      }
      await request.response.close();
    });
  }

  Future<void> dispose() async {
    if (watchSoonGate?.isCompleted == false) watchSoonGate!.complete();
    releaseLibrary();
    releaseTrending();
    releasePlans();
    router.dispose();
    auth.dispose();
    cache.dispose();
    analytics.dispose();
    options.dispose();
    ApiClient.useClientForTesting(null);
    _client.close();
    await session.events.close();
    await _artwork?.close(force: true);
  }
}

class _StartupHomeOffers extends FixtureAvailability {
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
