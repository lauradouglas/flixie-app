import 'package:flixie_app/core/analytics/posthog_analytics_backend.dart';
import 'package:flixie_app/core/analytics/analytics_backend.dart';
import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/analytics/shared_preferences_analytics_consent_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:posthog_flutter/src/posthog_flutter_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Platform extends PosthogFlutterPlatformInterface {
  PostHogConfig? config;
  final events = <String>[];
  final payloads = <Map<String, Object>?>[];
  final states = <bool>[];
  @override
  Future<void> setup(PostHogConfig config) async => this.config = config;
  @override
  Future<void> enable() async => states.add(true);
  @override
  Future<void> disable() async => states.add(false);
  @override
  Future<void> close() async {}
  @override
  Future<void> capture(
      {required String eventName,
      Map<String, Object>? properties,
      Map<String, Object>? userProperties,
      Map<String, Object>? userPropertiesSetOnce}) async {
    events.add(eventName);
    payloads.add(properties);
  }

  @override
  Future<void> screen(
      {required String screenName, Map<String, Object>? properties}) async {
    events.add(screenName);
  }
}

class _Backend implements AnalyticsBackend {
  _Backend({this.fail = false});
  final bool fail;
  final calls = <String>[];
  final payloads = <Map<String, Object>?>[];
  Future<void> record(String call) async {
    if (fail) throw StateError('provider unavailable');
    calls.add(call);
  }

  @override
  Future<void> setCollectionEnabled(bool enabled) => record('$enabled');
  @override
  Future<void> logEvent(String name, Map<String, Object>? parameters) {
    payloads.add(parameters);
    return record(name);
  }

  @override
  Future<void> logScreenView(String screenName) => record(screenName);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Platform platform;
  setUp(() {
    platform = _Platform();
    PosthogFlutterPlatformInterface.instance = platform;
  });
  tearDown(() => Posthog().close());

  test('provider failure cannot block collection changes or the other provider',
      () async {
    final healthy = _Backend();
    final backend = CompositeAnalyticsBackend([_Backend(fail: true), healthy]);
    await backend.setCollectionEnabled(true);
    await backend.logEvent('signup_completed', null);
    await backend.logScreenView('home');
    await backend.setCollectionEnabled(false);
    expect(healthy.calls, ['true', 'signup_completed', 'home', 'false']);
  });

  test('unknown consent and missing token never initialise PostHog', () async {
    final backend = PostHogAnalyticsBackend(projectToken: 'test');
    await backend.setCollectionEnabled(false);
    await backend.logEvent('signup_completed', null);
    expect(platform.config, isNull);
    final unconfigured = PostHogAnalyticsBackend(projectToken: '');
    await unconfigured.setCollectionEnabled(true);
    await unconfigured.logEvent('signup_completed', null);
    expect(platform.config, isNull);
    expect(platform.events, isEmpty);
  });

  test('allow enables manual events; withdrawal stops them', () async {
    final backend = PostHogAnalyticsBackend(projectToken: 'test');
    await backend.setCollectionEnabled(true);
    final config = platform.config!;
    expect(config.optOut, isTrue);
    expect(config.sessionReplay, isFalse);
    expect(config.captureApplicationLifecycleEvents, isFalse);
    expect(config.preloadFeatureFlags, isFalse);
    expect(config.rageClickConfig.enabled, isFalse);
    expect(config.personProfiles, PostHogPersonProfiles.never);
    await backend.logEvent('signup_completed', null);
    await backend.logScreenView('home');
    await backend.setCollectionEnabled(false);
    await backend.logEvent('watch_logged', null);
    await backend.logScreenView('profile');
    expect(platform.events, ['signup_completed', 'home']);
    expect(platform.states, [true, false]);
  });

  for (final target in [TargetPlatform.iOS, TargetPlatform.android]) {
    test('$target enriches each detail once, exclusively in PostHog', () async {
      debugDefaultTargetPlatformOverride = target;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      SharedPreferences.setMockInitialValues({
        SharedPreferencesAnalyticsConsentStore.key: 'accepted',
      });
      final firebase = _Backend();
      final analytics = AnalyticsController(
        backend: CompositeAnalyticsBackend([
          firebase,
          PostHogAnalyticsBackend(projectToken: 'test'),
        ]),
        consentStore: SharedPreferencesAnalyticsConsentStore(),
      );
      await analytics.initialize();
      // Simulate navigating away while details are in flight. The SDK would
      // otherwise attach this screen to every subsequent capture.
      await Posthog().screen(screenName: 'Home');
      platform.events.clear();
      for (final signedIn in [true, false]) {
        for (final (kind, id, label, key) in [
          (CatalogueKind.movie, 348, 'Alien', 'movie_title'),
          (CatalogueKind.show, 101, 'Alien: Earth', 'show_title'),
          (CatalogueKind.person, 9273, 'Amy Adams', 'person_name'),
        ]) {
          final view = analytics.beginCatalogueOpen(
            kind: kind,
            routeId: '$id',
            isAuthenticated: signedIn,
            source: DetailSource.search,
            parentContentType: 'movie',
          )!;
          final count = platform.events.length;
          await view.loaded(id + 1, 'Stale result');
          expect(platform.events, hasLength(count));
          await view.loaded(id, '  $label  ');
          await view.loaded(id, 'Duplicate');
          await view.finish();
          final person = kind == CatalogueKind.person;
          expect(platform.events, hasLength(count + 1));
          expect(platform.events.last,
              person ? 'person_opened' : 'content_opened');
          final shared = {
            'source': 'search',
            if (!person) 'content_type': kind.name,
            if (person) 'parent_content_type': 'movie',
          };
          expect(firebase.payloads, hasLength(count + 1));
          expect(firebase.payloads.last, shared);
          expect(platform.payloads.last, {
            ...shared,
            'content_type': kind.name,
            'app_platform': target == TargetPlatform.iOS ? 'ios' : 'android',
            r'$screen_name': switch (kind) {
              CatalogueKind.movie => 'Movie Detail',
              CatalogueKind.show => 'Show Detail',
              CatalogueKind.person => 'Person Detail',
            },
            'is_authenticated': signedIn,
            '${kind.name}_id': id,
            key: label,
          });
        }
      }
    });
  }

  test('opens do not cross consent changes or trust caller metadata', () async {
    SharedPreferences.setMockInitialValues(
        {'analytics_consent_v2': 'accepted'});
    final analytics = AnalyticsController(
      backend: PostHogAnalyticsBackend(projectToken: 'test'),
      consentStore: SharedPreferencesAnalyticsConsentStore(),
    );
    await analytics.initialize();
    PendingCatalogueOpen? open([String id = '348']) =>
        analytics.beginCatalogueOpen(
            kind: CatalogueKind.movie,
            routeId: id,
            isAuthenticated: null,
            source: DetailSource.search);
    expect(open(), isNull);
    expect(platform.config, isNull);
    await analytics.allow();
    for (final id in ['-1', '0', '2147483648', 'private']) {
      expect(open(id), isNull);
    }
    final pending = open()!;
    await analytics.decline();
    expect(open(), isNull);
    await analytics.allow();
    await pending.loaded(348, 'Alien');
    expect(platform.events, isEmpty);
    final early = open()!;
    await early.finish();
    await early.loaded(348, 'Too late');
    expect(platform.events, ['content_opened']);
    expect(platform.payloads.single, {
      'content_type': 'movie',
      'movie_id': 348,
      'source': 'search',
      'app_platform': 'android',
      r'$screen_name': 'Movie Detail',
    });
    for (final label in [
      ' ',
      'Untitled',
      'https://example.test',
      'a@b.net',
      'x' * 301
    ]) {
      await open()!.loaded(348, label);
      expect(platform.payloads.last, isNot(contains('movie_title')));
    }
    await analytics.logEvent('content_opened', {
      'content_type': 'show',
      'show_id': 42,
      'show_title': 'Injected',
      'is_authenticated': true,
      'app_platform': 'ios',
      'person_name': 'Private',
    });
    expect(platform.payloads.last, {'content_type': 'show'});
  });

  test('old acceptance requires renewed consent; old refusal is preserved',
      () async {
    final store = SharedPreferencesAnalyticsConsentStore();
    SharedPreferences.setMockInitialValues(
        {'analytics_consent_v1': 'accepted'});
    expect(await store.read(), AnalyticsConsent.unknown);
    SharedPreferences.setMockInitialValues(
        {'analytics_consent_v1': 'declined'});
    expect(await store.read(), AnalyticsConsent.declined);
    SharedPreferences.setMockInitialValues(
        {'analytics_consent_v2': 'declined'});
    expect(await store.read(), AnalyticsConsent.declined);
    await store.write(AnalyticsConsent.accepted);
    expect(await store.read(), AnalyticsConsent.accepted);
  });
}
