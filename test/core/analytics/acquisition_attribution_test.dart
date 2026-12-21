import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/analytics/acquisition_attribution.dart';
import 'package:flixie_app/core/analytics/analytics_backend.dart';
import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'package:flixie_app/core/analytics/campaign_attribution_store.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/features/authentication/presentation/pages/signup_screen.dart';
import 'package:flixie_app/features/discovery/presentation/pages/first_open_intro_screen.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import '../../app/router/watch_invite_startup_test.dart' show InviteAuth;
import '../../features/guest/guest_router_test.dart' show GuestReferrals;

class Backend implements AnalyticsBackend {
  final events = <({String name, Map<String, Object>? properties})>[];
  @override
  Future<void> logEvent(String name, Map<String, Object>? parameters) async {
    events.add((name: name, properties: parameters));
  }

  @override
  Future<void> logScreenView(String screenName) async {}
  @override
  Future<void> setCollectionEnabled(bool enabled) async {}
}

class Consent implements AnalyticsConsentStore {
  Consent(this.value);
  AnalyticsConsent value;
  @override
  Future<AnalyticsConsent> read() async => value;
  @override
  Future<void> write(AnalyticsConsent consent) async {
    value = consent;
  }
}

final instagram = Uri.parse(
    'https://www.flixie.co.uk/invite?utm_source=instagram&utm_medium=paid_social&utm_campaign=launch&utm_content=diary_video&fbclid=secret');

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GuestAccess.clear();
  });
  tearDown(GuestAccess.clear);

  testWidgets('welcome signup preserves first_open and revision through OAuth',
      (tester) async {
    final backend = Backend();
    final analytics = AnalyticsController(
        backend: backend, consentStore: Consent(AnalyticsConsent.accepted));
    await analytics.initialize();
    final auth = InviteAuth()..current = AuthStatus.unauthenticated;
    final router = GoRouter(initialLocation: '/welcome', routes: [
      GoRoute(
          path: '/welcome', builder: (_, __) => const FirstOpenIntroScreen()),
      GoRoute(
          path: '/auth/signup',
          builder: (_, state) => SignupScreen(
              referralStore: GuestReferrals(),
              entryPoint: state.uri.queryParameters['entry'])),
    ]);
    await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
        ],
        child: MaterialApp.router(
            theme: AppTheme.darkTheme, routerConfig: router)));
    await tester.pumpAndSettle();
    expect(backend.events, isEmpty);
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    final viewed = backend.events.singleWhere((e) => e.name == 'signup_viewed');
    expect(viewed.properties!['signup_entry_point'], 'first_open');
    expect(viewed.properties!['welcome_version'], 'smarter_picks_v2');
    final snapshot = analytics.signupAttribution(entryPoint: 'social_auth');
    await analytics.signupStarted(snapshot);
    await analytics.signupCompleted(snapshot);
    for (final event in backend.events) {
      expect(event.properties!['signup_platform'], 'android');
      expect(event.properties!['signup_entry_point'], 'first_open');
      expect(event.properties!['welcome_version'], 'smarter_picks_v2');
    }
    expect(analytics.signupAttribution(entryPoint: 'home'),
        isNot(contains('welcome_version')));
    await tester.pumpWidget(const SizedBox());
    router.dispose();
    auth.dispose();
    analytics.dispose();
  });

  test(
      'tags are controlled, normalized and never include raw URLs or click IDs',
      () {
    expect(
        AcquisitionAttribution.campaign(
            Uri.parse('flixie:///invite?utm_source=instagram'))!['utm_source'],
        'instagram');
    expect(AcquisitionAttribution.campaign(instagram), {
      'utm_source': 'instagram',
      'utm_medium': 'paid_social',
      'utm_campaign': 'launch',
      'utm_content': 'diary_video',
    });
    expect(
        AcquisitionAttribution.campaign(
            Uri.parse('https://evil.example/?utm_source=instagram')),
        isNull);
    expect(
        AcquisitionAttribution.campaign(
            Uri.parse('/?utm_source=private@email.test')),
        isNull);
    expect(
        AcquisitionAttribution.campaign(Uri.parse(
                '/?utm_source=Instagram&utm_content=private@email.test'))![
            'utm_content'],
        'unknown');
  });

  test(
      'campaign waits for consent, survives redirects and signup gets same tags',
      () async {
    final backend = Backend();
    final analytics = AnalyticsController(
        backend: backend, consentStore: Consent(AnalyticsConsent.unknown));
    await analytics.initialize();
    analytics.campaignLinkOpened(instagram);
    analytics.campaignLinkOpened(instagram);
    expect(backend.events, isEmpty);
    await analytics.allow();
    analytics
        .campaignLinkOpened(Uri.parse('/auth/signup?entry=guest_watchlist'));
    final context = analytics.signupAttribution(
        entryPoint: 'guest_watchlist', action: 'guest-watchlist');
    await analytics.signupViewed(context);
    await analytics.signupStarted(context);
    await analytics.signupCompleted(context);
    expect(backend.events.map((e) => e.name), [
      'campaign_link_opened',
      'signup_viewed',
      'signup_started',
      'signup_completed'
    ]);
    expect(backend.events.last.properties!['utm_source'], 'instagram');
    expect(backend.events.last.properties!['signup_entry_point'],
        'guest_watchlist');
    expect(
        analytics
            .signupAttribution(entryPoint: 'home')
            .containsKey('utm_source'),
        isFalse);
    analytics.dispose();
  });

  test(
      'decline discards pending tags and old signup snapshots cannot resurrect them',
      () async {
    final backend = Backend();
    final analytics = AnalyticsController(
        backend: backend, consentStore: Consent(AnalyticsConsent.unknown));
    await analytics.initialize();
    analytics.campaignLinkOpened(instagram);
    final stale = analytics.signupAttribution(entryPoint: 'home');
    await analytics.decline();
    analytics.campaignLinkOpened(instagram);
    await analytics.allow();
    await analytics.signupCompleted(stale);
    expect(
        backend.events.single.properties!.containsKey('utm_source'), isFalse);
    analytics.dispose();
  });

  test('last tagged campaign wins, direct opens preserve it, OAuth keeps entry',
      () async {
    final backend = Backend();
    final analytics = AnalyticsController(
        backend: backend, consentStore: Consent(AnalyticsConsent.accepted));
    await analytics.initialize();
    analytics.campaignLinkOpened(instagram);
    analytics.campaignLinkOpened(
        Uri.parse('/invite?utm_source=facebook&utm_campaign=friends'));
    analytics.campaignLinkOpened(instagram);
    analytics.campaignLinkOpened(Uri.parse('/'));
    final first = analytics.signupAttribution(
        entryPoint: 'movie_detail', action: 'review');
    expect(first['utm_source'], 'instagram');
    expect(analytics.signupAttribution(entryPoint: 'social_auth'), first);
    analytics.clearAcquisition();
    expect(
        analytics.signupAttribution(
            entryPoint: 'social_auth')['signup_entry_point'],
        'social_auth');
    analytics.dispose();
  });

  test(
      'campaign labels persist for restart without fabricating another arrival',
      () async {
    final store = CampaignAttributionStore();
    await store.write(AcquisitionAttribution.campaign(instagram));
    final backend = Backend();
    final analytics = AnalyticsController(
        backend: backend,
        consentStore: Consent(AnalyticsConsent.accepted),
        campaignStore: store);
    await analytics.initialize();
    expect(analytics.signupAttribution(entryPoint: 'home')['utm_campaign'],
        'launch');
    expect(backend.events, isEmpty);
    analytics.dispose();
  });

  test('expired or corrupt campaign storage is discarded', () async {
    final prefs = await SharedPreferences.getInstance();
    final store = CampaignAttributionStore();
    for (final raw in [
      'broken',
      jsonEncode({
        'utm_source': 'instagram',
        'captured_at':
            DateTime.now().subtract(const Duration(days: 31)).toIso8601String()
      })
    ]) {
      await prefs.setString(CampaignAttributionStore.key, raw);
      expect(await store.read(), isNull);
      expect(prefs.containsKey(CampaignAttributionStore.key), isFalse);
    }
  });

  test('dispatcher rejects unapproved attribution text', () async {
    final backend = Backend();
    final analytics = AnalyticsController(
        backend: backend, consentStore: Consent(AnalyticsConsent.accepted));
    await analytics.initialize();
    await analytics.logEvent('signup_completed', {
      'signup_entry_point': 'private@email.test',
      'signup_action': 'secret',
      'url': 'private'
    });
    expect(backend.events.single.properties, {
      'signup_entry_point': 'unknown',
      'signup_action': 'unknown',
      'signup_platform': 'android',
    });
    analytics.dispose();
  });

  testWidgets('real router retains campaign through referral redirect',
      (tester) async {
    final backend = Backend();
    final analytics = AnalyticsController(
        backend: backend, consentStore: Consent(AnalyticsConsent.accepted));
    await analytics.initialize();
    final auth = InviteAuth()..current = AuthStatus.unauthenticated;
    final router = buildRouter(auth, analytics, GuestReferrals());
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      context = c;
      return const SizedBox();
    })));
    router.go(
        '/invite?utm_source=instagram&utm_medium=paid_social&utm_campaign=launch&utm_content=diary_video');
    final result = await router.routeInformationParser
        .parseRouteInformationWithDependencies(
            router.routeInformationProvider.value, context);
    expect(result.uri.path, '/auth/signup');
    expect(result.uri.queryParameters['entry'], 'referral_link');
    final attribution = analytics.signupAttribution(
        entryPoint: result.uri.queryParameters['entry']);
    expect(attribution['utm_source'], 'instagram');
    expect(backend.events.where((e) => e.name == 'campaign_link_opened').length,
        1);
    router.dispose();
    auth.dispose();
    analytics.dispose();
  });

  test(
      'capture persists only after consent and withdrawal clears queued writes',
      () async {
    final backend = Backend();
    final store = CampaignAttributionStore();
    final analytics = AnalyticsController(
        backend: backend,
        consentStore: Consent(AnalyticsConsent.unknown),
        campaignStore: store);
    await analytics.initialize();
    analytics.campaignLinkOpened(instagram);
    await Future<void>.delayed(Duration.zero);
    expect(await store.read(), isNull);
    await analytics.allow();
    await Future<void>.delayed(Duration.zero);
    expect((await store.read())!['utm_source'], 'instagram');
    await analytics.decline();
    await Future<void>.delayed(Duration.zero);
    expect(await store.read(), isNull);
    analytics.dispose();
  });

  for (final path in [
    '/movies/348',
    '/shows/348',
    '/play/popcorn-catch',
    '/guest-watchlist'
  ]) {
    testWidgets('guest account choice from $path reaches signup with origin',
        (tester) async {
      final backend = Backend();
      final analytics = AnalyticsController(
          backend: backend,
          consentStore: Consent(path == '/guest-watchlist'
              ? AnalyticsConsent.unknown
              : AnalyticsConsent.accepted));
      await analytics.initialize();
      analytics.campaignLinkOpened(instagram);
      final auth = InviteAuth()..current = AuthStatus.unauthenticated;
      final router = GoRouter(initialLocation: path, routes: [
        GoRoute(
            path: path,
            builder: (context, state) => Scaffold(
                body: FilledButton(
                    onPressed: () => GuestAccess.require(context,
                        path: path, intent: 'review'),
                    child: const Text('Write review')))),
        GoRoute(
            path: '/auth/signup',
            builder: (context, state) => SignupScreen(
                referralStore: GuestReferrals(),
                entryPoint: state.uri.queryParameters['entry'])),
      ]);
      await tester.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
          ],
          child: MaterialApp.router(
              theme: AppTheme.darkTheme, routerConfig: router)));
      await tester.tap(find.text('Write review'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create account & review'));
      await tester.pumpAndSettle();
      if (path == '/guest-watchlist') {
        expect(backend.events, isEmpty);
        await analytics.allow();
        await tester.pump();
      }
      final event =
          backend.events.singleWhere((e) => e.name == 'signup_viewed');
      expect(event.properties!['signup_entry_point'],
          AcquisitionAttribution.entryForPath(path));
      expect(event.properties!['signup_action'], 'review');
      expect(event.properties!['utm_source'], 'instagram');
      await tester.pump();
      expect(backend.events.where((e) => e.name == 'signup_viewed').length, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      router.dispose();
      auth.dispose();
      analytics.dispose();
    });
  }
}
