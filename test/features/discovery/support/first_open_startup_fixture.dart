import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/analytics/analytics_backend.dart';
import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'package:flixie_app/core/analytics/analytics_consent_prompt.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/features/guest/data/first_open_store.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import '../../guest/guest_router_test.dart' show GuestReferrals;
import 'discovery_fixture.dart' show DiscoveryGuestAuth;

class ColdStartDiscoveryAuth extends DiscoveryGuestAuth {
  AuthStatus current = AuthStatus.unknown;
  @override
  AuthStatus get status => current;
  void resolveGuest() {
    current = AuthStatus.unauthenticated;
    notifyListeners();
  }
}

class SlowWelcomePreferences extends InMemorySharedPreferencesStore {
  SlowWelcomePreferences() : super.empty();
  final release = Completer<void>();
  @override
  Future<bool> setValue(String type, String key, Object value) async {
    if (key.endsWith(FirstOpenStore.welcomeSeenKey)) await release.future;
    return super.setValue(type, key, value);
  }
}

class StartupConsentStore implements AnalyticsConsentStore {
  AnalyticsConsent value = AnalyticsConsent.unknown;
  @override
  Future<AnalyticsConsent> read() async => value;
  @override
  Future<void> write(AnalyticsConsent consent) async => value = consent;
}

class StartupAnalyticsBackend implements AnalyticsBackend {
  final collectionStates = <bool>[];
  @override
  Future<void> setCollectionEnabled(bool enabled) async {
    collectionStates.add(enabled);
  }

  @override
  Future<void> logEvent(String name, Map<String, Object>? parameters) async {}
  @override
  Future<void> logScreenView(String screenName) async {}
}

/// Fresh-install fixture: unresolved auth, duplicated refresh, delayed native
/// storage and real consent routing. No Firebase account or network is used.
class FirstOpenStartupFixture {
  final auth = ColdStartDiscoveryAuth();
  final preferences = SlowWelcomePreferences();
  final consent = StartupConsentStore();
  final backend = StartupAnalyticsBackend();
  late final AnalyticsController analytics =
      AnalyticsController(backend: backend, consentStore: consent);
  late final GoRouter router = buildRouter(auth, analytics, GuestReferrals());
  late SharedPreferencesStorePlatform _original;
  final requests = <http.Request>[];

  Future<void> install() async {
    SharedPreferences.setMockInitialValues({});
    _original = SharedPreferencesStorePlatform.instance;
    SharedPreferencesStorePlatform.instance = preferences;
    GuestAccess.clear();
    await analytics.initialize();
    ApiClient.useClientForTesting(MockClient((request) async {
      requests.add(request);
      if (request.method != 'GET') {
        throw StateError('Unexpected fixture write');
      }
      return http.Response(
          jsonEncode(request.url.path == '/guest/home'
              ? {'activity': [], 'genres': []}
              : request.url.path == '/guest/community/activity'
                  ? {'items': [], 'nextCursor': null}
                  : <Object>[]),
          200,
          headers: {'content-type': 'application/json'});
    }));
  }

  Widget app() => MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
          ],
          child: MaterialApp.router(
              theme: AppTheme.darkTheme,
              debugShowCheckedModeBanner: false,
              routerConfig: router,
              builder: (_, child) =>
                  RoutedAnalyticsConsentPrompt(router: router, child: child!)));

  void releaseStorage() {
    if (!preferences.release.isCompleted) preferences.release.complete();
  }

  void dispose() {
    releaseStorage();
    router.dispose();
    auth.dispose();
    analytics.dispose();
    SharedPreferencesStorePlatform.instance = _original;
    ApiClient.useClientForTesting(null);
  }
}
