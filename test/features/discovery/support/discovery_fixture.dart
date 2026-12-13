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
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/l10n/localization.dart';
import '../../guest/guest_router_test.dart' show GuestAuth, GuestReferrals;
import '../../movies/movie_detail_action_flow_test.dart' show ActionAnalytics;

class DiscoveryGuestAuth extends GuestAuth {
  @override
  List<MovieShort> get cachedTrending => const [];
  @override
  int get unreadNotificationCount => 0;
}

/// Offline fixture using the production router and real discovery/search UI.
class DiscoveryFixture {
  final auth = DiscoveryGuestAuth(), analytics = ActionAnalytics();
  late final GoRouter router = buildRouter(auth, analytics, GuestReferrals());
  final requests = <http.Request>[];

  void install() {
    ApiClient.useClientForTesting(MockClient((request) async {
      requests.add(request);
      if (request.method != 'GET') throw StateError('Unexpected fixture write');
      final path = request.url.path;
      final Object data = path == '/search'
          ? {'page': 1, 'totalPages': 0, 'totalResults': 0, 'results': []}
          : path == '/guest/home'
              ? {'activity': [], 'genres': []}
              : path == '/guest/community/activity'
                  ? {'items': [], 'nextCursor': null}
                  : <Object>[];
      return http.Response(jsonEncode(data), 200,
          headers: {'content-type': 'application/json'});
    }));
  }

  Widget app(
          {double textScale = 1, Locale? locale = const Locale('en', 'GB')}) =>
      MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
          ],
          child: MaterialApp.router(
              theme: AppTheme.darkTheme,
              debugShowCheckedModeBanner: false,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              localeListResolutionCallback: resolveEnglishLocale,
              locale: locale,
              routerConfig: router,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(textScale)),
                  child: child!)));

  void dispose() {
    router.dispose();
    auth.dispose();
    analytics.dispose();
    ApiClient.useClientForTesting(null);
  }
}
