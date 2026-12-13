import 'package:flixie_app/core/analytics/analytics_backend.dart';
import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'package:flixie_app/core/analytics/first_open_analytics_store.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/analytics/shared_preferences_analytics_consent_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Backend implements AnalyticsBackend {
  final events = <String>[];
  final parameters = <Map<String, Object>?>[];
  bool enabled = false;

  @override
  Future<void> setCollectionEnabled(bool value) async => enabled = value;

  @override
  Future<void> logEvent(String name, Map<String, Object>? properties) async {
    expect(enabled, isTrue);
    events.add(name);
    parameters.add(properties);
  }

  @override
  Future<void> logScreenView(String screenName) async {}
}

AnalyticsController _controller(_Backend backend,
    {bool enabled = true, FirstOpenAnalyticsStore? store}) {
  final controller = AnalyticsController(
    backend: backend,
    consentStore: SharedPreferencesAnalyticsConsentStore(),
    firstOpenStore: store ?? FirstOpenAnalyticsStore(enabled: enabled),
  );
  addTearDown(controller.dispose);
  return controller;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('fresh guest first open waits for consent and records once without data',
      () async {
    final backend = _Backend();
    final controller = _controller(backend);
    await controller.initialize();
    expect(controller.consent, AnalyticsConsent.unknown);
    expect(backend.events, isEmpty);

    await Future.wait([controller.allow(), controller.allow()]);
    expect(backend.events, ['app_first_open']);
    expect(backend.parameters.single, isNull);

    final restartedBackend = _Backend();
    await _controller(restartedBackend).initialize();
    expect(restartedBackend.events, isEmpty);
  });

  test('unknown consent can survive restart before the guest decides',
      () async {
    await _controller(_Backend()).initialize();
    final backend = _Backend();
    final restarted = _controller(backend);
    await restarted.initialize();
    expect(backend.events, isEmpty);
    await restarted.allow();
    expect(backend.events, ['app_first_open']);
  });

  test('declining suppresses first open after later settings opt-in or restart',
      () async {
    final backend = _Backend();
    final controller = _controller(backend);
    await controller.initialize();
    await controller.decline();
    await controller.allow();
    await _controller(backend).initialize();
    expect(backend.events, isEmpty);
  });

  for (final existingPreferences in <Map<String, Object>>[
    {'analytics_consent_v2': 'accepted'},
    {'analytics_consent_v2': 'declined'},
    {'analytics_consent_v1': 'accepted'},
    {'guest_welcome_seen_v1': true},
    {'theme_mode': 'dark'},
  ]) {
    test('existing install is not backfilled: $existingPreferences', () async {
      SharedPreferences.setMockInitialValues(existingPreferences);
      final backend = _Backend();
      final controller = _controller(backend);
      await controller.initialize();
      await controller.allow();
      expect(backend.events, isEmpty);
    });
  }

  test('development, web and emulator bootstrap can disable first-use tracking',
      () async {
    final backend = _Backend();
    final controller = _controller(backend, enabled: false);
    await controller.initialize();
    await controller.allow();
    expect(backend.events, isEmpty);
    expect(
        (await SharedPreferences.getInstance())
            .containsKey(FirstOpenAnalyticsStore.key),
        isFalse);
  });

  test('bootstrap prepares fresh state before other preferences are written',
      () async {
    final store = FirstOpenAnalyticsStore(enabled: true);
    await store.prepareLaunch();
    await (await SharedPreferences.getInstance())
        .setString('theme_mode', 'dark');
    final backend = _Backend();
    final controller = _controller(backend, store: store);
    await controller.initialize();
    await controller.allow();
    expect(backend.events, ['app_first_open']);
  });
}
