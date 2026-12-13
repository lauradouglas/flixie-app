import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/analytics_backend.dart';
import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/l10n/localization.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../features/guest/guest_router_test.dart' show GuestReferrals;
import 'watchlist_auth.dart';

class NavigationAuth extends TestAuth {
  String viewer = 'viewer';
  @override
  Future<bool> ensureLibraryLoaded() async => true;
  @override
  AuthStatus get status => AuthStatus.authenticated;
  @override
  Listenable get authStatusListenable => this;
  @override
  bool get termsVerified => true;
  @override
  bool get needsSocialProfile => false;
  @override
  bool get isLoading => false;
  @override
  int get unreadNotificationCount => 0;
  @override
  User get dbUser => User(
          id: viewer,
          username: 'Casey',
          email: '',
          iconColorId: 0,
          completedSetup: true,
          darkMode: true,
          watchedMovies: const [],
          watchedShows: const [],
          movieWatchlist: [
            for (final (id, title) in [(348, 'Alien'), (557, 'Spider-Man')])
              WatchlistMovie(
                  id: 'saved-$id',
                  userId: viewer,
                  movieId: id,
                  movie: WatchlistMovieDetails(
                      id: id,
                      title: title,
                      runtime: 117,
                      releaseDate: id == 348 ? '1979-05-25' : '2002-05-01')),
          ],
          showWatchlist: const [],
          favoriteMovies: const [],
          favoriteShows: const [],
          favoritePeople: const [],
          favoriteGenres: const []);
}

class NavigationAnalyticsBackend implements AnalyticsBackend {
  final events = <(String, Map<String, Object>?)>[];
  final screens = <String>[];
  @override
  Future<void> setCollectionEnabled(bool enabled) async {}
  @override
  Future<void> logEvent(String name, Map<String, Object>? parameters) async {
    events.add((name, parameters));
  }

  @override
  Future<void> logScreenView(String name) async {
    screens.add(name);
  }
}

class NavigationConsent implements AnalyticsConsentStore {
  AnalyticsConsent value = AnalyticsConsent.accepted;
  @override
  Future<AnalyticsConsent> read() async => value;
  @override
  Future<void> write(AnalyticsConsent consent) async {
    value = consent;
  }
}

/// The production router with isolated fictional HTTP data and consent storage.
class PickNavigationFixture {
  final auth = NavigationAuth(), cache = WatchRequestCache();
  final backend = NavigationAnalyticsBackend();
  late final analytics =
      AnalyticsController(backend: backend, consentStore: NavigationConsent());
  late final GoRouter router = buildRouter(auth, analytics, GuestReferrals());
  late final http.Client client = MockClient(_handle);
  final requests = <http.Request>[];
  int picks = 0;
  Completer<void>? pickerGate;
  bool failPreview = false;
  bool missingGroup = false;
  final movie = <String, Object>{
    'id': 348,
    'title': 'Alien',
    'name': 'Alien',
    'overview': 'An isolated fictional film example for navigation testing.',
    'runtime': 117,
    'releaseDate': '1979-05-25',
    'genres': <Object>[]
  };

  Future<void> install() async {
    ApiClient.useClientForTesting(client);
    await analytics.initialize();
    cache.syncUser(auth.viewer);
  }

  Map<String, Object?> plan(String id, {bool pending = false}) => {
        'id': id,
        'requesterId': 'jamie',
        'recipientId': auth.viewer,
        'status': pending ? 'PENDING' : 'ACCEPTED',
        'type': 'MOVIE_WATCH_REQUEST',
        'requester': {
          'id': 'jamie',
          'username': 'Jamie',
          'profileBadges': ['EARLY_ADOPTER']
        },
        'recipient': {'id': auth.viewer, 'username': 'Casey'},
        'movie': {'id': 348, 'title': pending ? 'Spider-Man' : 'Alien'},
        'scheduledFor': pending
            ? null
            : DateTime.now()
                .add(const Duration(hours: 2))
                .toUtc()
                .toIso8601String(),
        'scheduleStatus': pending ? 'NONE' : 'AGREED',
        'scheduleProposals': <Object>[],
        'watchConfirmations': <Object>[],
        'candidates': <Object>[],
      };
  Future<http.Response> _handle(http.Request r) async {
    requests.add(r);
    if (r.url.path == '/watch-plans') {
      return http.Response(jsonEncode({'plans': []}), 200,
          headers: {'content-type': 'application/json'});
    }
    final p = r.url.path;
    Object? data;
    if (r.method == 'POST' && p == '/recommendations/pick-for-us') {
      picks++;
      await pickerGate?.future;
      data = {
        'choices': [movie],
        'search': {'outcome': 'matches'}
      };
    } else if (r.method == 'POST' && p.endsWith('/user/rating')) {
      data = null;
    } else if (r.method != 'GET') {
      throw StateError('Unexpected fixture write: ${r.method} $p');
    } else if (p.endsWith('/watchlists')) {
      data = {
        'movieWatchlistWithWatchedStatus': [
          for (final (id, title) in [(348, 'Alien'), (557, 'Spider-Man')])
            {
              'movieId': id,
              'userId': auth.viewer,
              'watched': false,
              'movie': {
                'id': id,
                'title': title,
                'runtime': 117,
                'releaseDate': id == 348 ? '1979-05-25' : '2002-05-01',
                'genres': <Object>[]
              }
            }
        ],
        'showWatchlistWithWatchedStatus': <Object>[],
      };
    } else if (p.startsWith('/groups/user/')) {
      data = missingGroup
          ? <Object>[]
          : [
              {
                'id': 'fixture-group',
                'name': 'Alien fans',
                'ownerId': auth.viewer,
                'memberCount': 3
              }
            ];
    } else if (p == '/groups/fixture-group') {
      data = {
        'id': 'fixture-group',
        'name': 'Alien fans',
        'ownerId': auth.viewer,
        'memberCount': 3
      };
    } else if (p == '/groups/fixture-group/members') {
      data = [
        for (final id in [auth.viewer, 'fixture-robin', 'fixture-jo'])
          {
            'groupId': 'fixture-group',
            'memberId': id,
            'role': id == auth.viewer ? 'OWNER' : 'MEMBER',
            'inviteStatus': 'ACCEPTED',
            'user': {
              'id': id,
              'username': id == auth.viewer
                  ? 'Casey'
                  : id == 'fixture-robin'
                      ? 'Robin'
                      : 'Jo',
              'profileBadges': ['FOUNDER']
            }
          }
      ];
    } else if (p.endsWith('/activity/feed')) {
      data = {'items': <Object>[], 'reactions': <String, Object>{}};
    } else if (p.startsWith('/requests/')) {
      if (failPreview) return http.Response('{}', 503);
      data = [plan('alien'), plan('spider-man', pending: true)];
    } else if (p == '/groups/home/watch-plans') {
      if (failPreview) return http.Response('{}', 503);
      data = {'groups': <Object>[]};
    } else if (p == '/search') {
      data = {
        'page': 1,
        'totalPages': 1,
        'totalResults': 1,
        'results': [
          {'id': 348, 'title': 'Alien', 'media_type': 'movie'}
        ]
      };
    } else if (p == '/movies/id/348') {
      data = movie;
    } else if (p.contains('/credits')) {
      data = {'cast': <Object>[], 'crew': <Object>[]};
    } else if (p.contains('/friends/') || p.startsWith('/friends/')) {
      data = {
        'friendships': [
          {
            'id': 'fixture-edge',
            'friend': {
              'id': 'fixture-robin',
              'username': 'Robin',
              'initials': 'R',
              'profileBadges': ['FOUNDER']
            },
            'createdAt': '',
            'updatedAt': ''
          }
        ],
        'pendingFriends': <Object>[],
        'requestedFriends': <Object>[]
      };
    } else if (p.contains('/activity')) {
      data = {'items': <Object>[], 'nextCursor': null};
    } else if (p.contains('/watch-requests/')) {
      data = {'request': plan('alien'), 'needsWatchConfirmation': false};
    } else if (p.startsWith('/users/') && p.endsWith('/watch-providers')) {
      data = {'watchProviders': <Object>[]};
    } else if (p.contains('/watch/providers') ||
        p.endsWith('/watch-providers')) {
      data = {'flatrate': <Object>[], 'rent': <Object>[], 'buy': <Object>[]};
    } else if (p.endsWith('/friend-summary')) {
      data = {
        'friendCount': 0,
        'watchedCount': 0,
        'favouriteCount': 0,
        'watchlistCount': 0
      };
    } else if (p.endsWith('/images')) {
      data = {'backdrops': <Object>[], 'posters': <Object>[]};
    } else {
      data = <Object>[];
    }
    return http.Response(jsonEncode(data), 200,
        headers: {'content-type': 'application/json'});
  }

  Widget app({double textScale = 1, bool light = false}) => MultiProvider(
          providers: [
            Provider<MovieService>(create: (_) => MovieService()),
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
            ChangeNotifierProvider<WatchRequestCache>.value(value: cache),
          ],
          child: MaterialApp.router(
              debugShowCheckedModeBanner: false,
              theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
              routerConfig: router,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(textScale)),
                  child: child!)));
  void changeAccount() {
    auth.viewer = 'another-viewer';
    cache.syncUser(auth.viewer);
    auth.notifyOnly();
  }

  void dispose() {
    router.dispose();
    cache.dispose();
    auth.dispose();
    analytics.dispose();
    ApiClient.useClientForTesting(null);
    client.close();
  }
}
