import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/authentication/presentation/controllers/signup_services_controller.dart';
import 'package:flixie_app/models/country.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'signup_journey_test.dart' show JourneySetup;

class _Service extends JourneySetup {
  Completer<List<Country>>? countryGate;
  Completer<List<WatchProvider>>? savedGate;
  int providerReads = 0, savedReads = 0;
  bool failCountries = false;
  @override
  Future<List<Country>> countries() {
    if (failCountries) throw StateError('Fixture offline');
    return countryGate?.future ?? super.countries();
  }

  @override
  Future<List<WatchProvider>> providers() {
    providerReads++;
    return super.providers();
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
