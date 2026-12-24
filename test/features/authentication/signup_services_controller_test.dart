import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/authentication/presentation/controllers/signup_services_controller.dart';
import 'package:flixie_app/models/country.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'signup_journey_test.dart' show JourneySetup;

class _Service extends JourneySetup {
  Completer<List<Country>>? countryGate;
  Completer<List<WatchProvider>>? savedGate;
  final catalogues = <int, Completer<List<WatchProvider>>>{};
  int providerReads = 0, savedReads = 0;
  bool failCountries = false;
  int? savedCountry;
  @override
  Future<void> saveCountry(String id, Country country) async {
    savedCountry = country.id;
  }

  @override
  Future<List<Country>> countries() {
    if (failCountries) throw StateError('Fixture offline');
    return countryGate?.future ?? super.countries();
  }

  @override
  Future<List<WatchProvider>> providers(int countryId) {
    providerReads++;
    return catalogues[countryId]?.future ?? super.providers(countryId);
  }

  @override
  Future<List<WatchProvider>> savedProviders(String id) {
    savedReads++;
    return savedGate?.future ?? super.savedProviders(id);
  }
}

void main() {
  SignupServicesController create(_Service service,
          {bool Function()? current}) =>
      SignupServicesController(
          service: service,
          userId: 'fixture',
          countryId: 1,
          isCurrentUser: current ?? () => true);

  test('country/services load, filter and preserve explicit choices', () async {
    final controller = create(_Service());
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.country?.name, 'United Kingdom');
    controller.selectProvider(1, true);
    controller.changeProviderQuery('no matching service');
    expect(controller.visibleProviders, isEmpty);
    expect(controller.selectedProviders, {1});
    controller.setBusy(true);
    controller.clearProviders();
    expect(controller.selectedProviders, {1});
    expect(() => controller.selectedProviders.clear(), throwsUnsupportedError);
  });

  test('loads in parallel and publishes nothing after an account switch',
      () async {
    var current = true;
    final service = _Service()..countryGate = Completer();
    final controller = create(service, current: () => current);
    final pending = controller.load();
    expect(service.providerReads, 1);
    expect(service.savedReads, 1);
    current = false;
    service.countryGate!.complete([]);
    await pending;
    await controller.load();
    expect(service.providerReads, 1);
    expect(service.savedReads, 1);
    expect(controller.providers, isEmpty);
    expect(controller.selectedProviders, isEmpty);
    expect(controller.countries, isEmpty);
    controller.dispose();
  });

  test('late saved services cannot overwrite a newer selection', () async {
    final service = _Service()..savedGate = Completer();
    final controller = create(service);
    addTearDown(controller.dispose);
    final pending = controller.load();
    await Future<void>.delayed(Duration.zero);
    controller.selectProvider(1, true);
    service.savedGate!.complete([]);
    await pending;
    expect(controller.selectedProviders, {1});
  });

  const france =
      Country(id: 3, abbreviation: 'FR', name: 'France', nativeName: 'France');
  test('a late catalogue cannot replace a more recent country choice',
      () async {
    final service = _Service();
    final uk = service.catalogues[1] = Completer();
    final fr = service.catalogues[3] = Completer();
    final controller = create(service);
    addTearDown(controller.dispose);
    final loading = controller.load();
    await Future<void>.delayed(Duration.zero);
    expect(controller.servicesLoading, isTrue);
    final changed = controller.chooseCountry(france);
    fr.complete([
      WatchProvider.fromJson({'id': 381, 'providerName': 'Canal+'})
    ]);
    await changed;
    controller.selectProvider(381, true);
    uk.complete([
      WatchProvider.fromJson({'id': 38, 'providerName': 'BBC iPlayer'})
    ]);
    await loading;
    controller.selectProvider(38, true);
    expect(controller.country, france);
    expect(controller.visibleProviders.single.providerName, 'Canal+');
    expect(controller.selectedProviders, {381});
  });

  test('pending or empty catalogues allow saving only the new country',
      () async {
    final service = _Service();
    final controller = create(service);
    addTearDown(controller.dispose);
    await controller.load();
    controller.selectProvider(1, true);
    final fr = service.catalogues[3] = Completer();
    final changed = controller.chooseCountry(france);
    expect(controller.visibleProviders, isEmpty);
    expect(controller.selectedProviders, isEmpty);
    expect(controller.canSave, isTrue);
    await controller.persistWatching();
    expect(service.savedCountry, 3);
    expect(service.watchingSaves, 0);
    fr.complete([]);
    await changed;
    expect(controller.servicesLoading, isFalse);
    expect(controller.servicesUnavailable, isFalse);
    expect(controller.countryOnly, isTrue);
    expect(controller.canSave, isTrue);
    await controller.persistWatching();
    expect(service.watchingSaves, 0);
  });

  test('no country means no provider request until a country is picked',
      () async {
    final service = _Service();
    final controller = SignupServicesController(
      service: service,
      userId: 'fixture',
      countryId: null,
      isCurrentUser: () => true,
    );
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.country, isNull);
    expect(service.providerReads, 0);
    await controller.chooseCountry(controller.countries.single);
    expect(service.providerReads, 1);
    expect(controller.visibleProviders.single.providerName, 'Netflix');
  });

  test(
      'a failed service lookup allows a country-only save without clearing subscriptions',
      () async {
    final service = _Service()..savedGate = Completer();
    final controller = create(service);
    addTearDown(controller.dispose);
    final loading = controller.load();
    service.savedGate!.completeError(StateError('Fixture offline'));
    await loading;
    expect(controller.servicesUnavailable, isTrue);
    expect(controller.canSave, isTrue);
    await controller.persistWatching();
    expect(service.savedCountry, 1);
    expect(service.watchingSaves, 0);
    service.savedGate = null;
    await controller.load();
    expect(controller.servicesUnavailable, isFalse);
    expect(controller.visibleProviders.single.providerName, 'Netflix');
  });

  test('failed load remains retryable without advancing or completing setup',
      () async {
    final service = _Service()..failCountries = true;
    final controller = create(service);
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.error, isNotNull);
    expect(controller.loading, isFalse);
    service.failCountries = false;
    await controller.load();
    expect(controller.error, isNull);
    expect(controller.country?.id, 1);
    expect(controller.loading, isFalse);
  });
}
