import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';
import 'package:flixie_app/l10n/localization.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import '../../patrol_test/support/person_detail_fixture.dart';
import '../features/guest/guest_router_test.dart' show GuestReferrals;
import '../features/movies/movie_detail_action_flow_test.dart'
    show ActionAnalytics;
import 'pick_navigation_fixture.dart' show NavigationAuth;

/// Fictional, read-only transport for the production Cast -> Person -> Back flow.
class CastNavigationFixture {
  final auth = NavigationAuth(), analytics = ActionAnalytics();
  late final GoRouter router = buildRouter(auth, analytics, GuestReferrals());
  final reads = <String>[];
  bool failCast = false;
  bool supportsPreviews = false;
  final creditViews = <String>[];
  late final client = MockClient((request) async {
    final path = request.url.path;
    final ratingRead = request.method == 'POST' &&
        (path == '/movies/101/user/rating' || path == '/shows/101/user/rating');
    if (request.method != 'GET' && !ratingRead) {
      throw StateError('Unexpected fixture write');
    }
    reads.add(path);
    Object body;
    if (ratingRead) {
      body = {'rating': null, 'recommended': null};
    } else if (path.endsWith('/watch-providers')) {
      body = {'watchProviders': <Object>[]};
    } else if (path.contains('/lists/containing/')) {
      body = {'listIds': []};
    } else if (path == '/movies/101/friend-summary' ||
        path == '/shows/101/friend-summary') {
      body = {
        'friendCount': 0,
        'watchedCount': 0,
        'favouriteCount': 0,
        'watchlistCount': 0
      };
    } else if (path == '/movies/101/images') {
      body = {'backdrops': <Object>[], 'posters': <Object>[]};
    } else if (RegExp(r'^/(movies|shows)/101/credits$').hasMatch(path)) {
      final view = request.url.queryParameters['view'] ?? 'legacy';
      creditViews.add(view);
      if (failCast) return http.Response('{}', 404);
      final preview = supportsPreviews && view == 'detail';
      final count = preview ? (path.startsWith('/shows/') ? 12 : 6) : 45;
      body = {
        if (preview) 'hasMoreCast': true,
        'cast': [
          for (var i = 1; i <= count; i++)
            {
              'id': i,
              'name': 'Casey Fixture ${i.toString().padLeft(2, '0')}',
              'character': 'Alien explorer $i',
              'order': i,
            }
        ],
        'crew': <Object>[]
      };
    } else if (path.startsWith('/people/')) {
      final id = int.parse(path.split('/')[2]);
      body = path.endsWith('/credits')
          ? personFixtureCredits(count: 3)
          : path.endsWith('/images')
              ? <Object>[]
              : personFixtureData(id);
    } else if (path == '/movies/id/101') {
      body = {'id': 101, 'title': 'Alien'};
    } else if (path == '/shows/id/101') {
      body = {'id': 101, 'name': 'Alien: Earth'};
    } else {
      body = <Object>[];
    }
    return http.Response(jsonEncode(body), 200,
        headers: {'content-type': 'application/json'});
  });

  void install() {
    MovieCacheService().clearCache();
    ApiClient.useClientForTesting(client);
  }

  Widget app({double scale = 1, bool dark = true}) => MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
          Provider<MovieService>(create: (_) => MovieService()),
        ],
        child: MaterialApp.router(
          theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
          routerConfig: router,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
        ),
      );

  void dispose() {
    router.dispose();
    auth.dispose();
    analytics.dispose();
    client.close();
    ApiClient.useClientForTesting(null);
    MovieCacheService().clearCache();
  }
}
