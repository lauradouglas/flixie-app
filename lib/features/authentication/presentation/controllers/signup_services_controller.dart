import 'dart:collection';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/models/country.dart';
import 'package:flixie_app/models/watch_provider.dart';
import '../../data/setup_service.dart';
import '../../models/signup_country.dart';

/// Optional country, services and availability choices for one signup account.
class SignupServicesController extends ChangeNotifier {
  SignupServicesController(
      {required this.service,
      required this.userId,
      required this.countryId,
      this.deviceRegion,
      required this.isCurrentUser});
  final SetupService service;
  final String userId;
  final int? countryId;
  final String? deviceRegion;
  final bool Function() isCurrentUser;
  bool _disposed = false, _busy = false, _loading = true;
  int _loadRevision = 0, _selectionRevision = 0;
  String? _error;
  String _providerQuery = '';
  bool _allServices = false;
  List<Country> _countries = [];
  Country? _country;
  List<WatchProvider> _providers = [];
  final Set<int> _selectedProviders = {};
  bool _saved = false;
  bool _servicesUnavailable = false, _servicesLoading = false;
  bool _hasProviderDraft = false;
  bool? availabilityAlertsChoice;

  bool get active => !_disposed && isCurrentUser();
  bool get busy => _busy;
  bool get loading => _loading;
  bool get saved => _saved;
  bool get servicesUnavailable => _servicesUnavailable;
  bool get servicesLoading => _servicesLoading;
  bool get countryOnly =>
      _servicesLoading || _servicesUnavailable || _providers.isEmpty;
  bool get canSave =>
      !_busy &&
      !_loading &&
      _error == null &&
      _country != null &&
      (countryOnly ||
          availabilityAlertsChoice != true ||
          _selectedProviders.isNotEmpty);
  String? get error => _error;
  Country? get country => _country;
  List<Country> get countries => UnmodifiableListView(_countries);
  List<WatchProvider> get providers => UnmodifiableListView(_providers);
  Set<int> get selectedProviders =>
      countryOnly ? const <int>{} : UnmodifiableSetView(_selectedProviders);
  // Keep country-only setup short, while leaving saved services visible.
  List<WatchProvider>? _filtered;
  List<WatchProvider> get _matches =>
      _filtered ??= setupProviders(_providers, query: _providerQuery);
  static const _previewCount = 5;
  bool get canShowMore =>
      !_allServices &&
      _providerQuery.trim().isEmpty &&
      _matches
          .skip(_previewCount)
          .any((p) => !_selectedProviders.contains(p.id));
  List<WatchProvider> get visibleProviders {
    final matches = _matches;
    if (_allServices || _providerQuery.trim().isNotEmpty) {
      return UnmodifiableListView(matches);
    }
    return [
      ...matches.take(_previewCount),
      ...matches
          .skip(_previewCount)
          .where((p) => _selectedProviders.contains(p.id)),
    ];
  }

  void showAllServices() => _update(() => _allServices = true);

  void _update(VoidCallback change) {
    if (!active) return;
    change();
    notifyListeners();
  }

  void setBusy(bool value) => _update(() => _busy = value);
  void changeProviderQuery(String value) => _update(() {
        _providerQuery = value;
        _filtered = null;
      });
  Future<void> chooseCountry(Country value) async {
    if (!active || _busy) return;
    _update(() {
      _providerQuery = '';
      _filtered = null;
      _allServices = false;
    });
    if (_country?.id == value.id && !_servicesUnavailable) return;
    await _showCountry(value, ++_loadRevision);
  }

  void selectProvider(int id, bool selected) => _update(() {
        if (_busy ||
            (!_servicesLoading && !_providers.any((p) => p.id == id))) {
          return;
        }
        _selectionRevision++;
        selected ? _selectedProviders.add(id) : _selectedProviders.remove(id);
      });
  void clearProviders() => _update(() {
        if (_busy) return;
        _selectionRevision++;
        _selectedProviders.clear();
      });
  void chooseAvailabilityAlerts(bool enabled) => _update(() {
        if (!_busy) availabilityAlertsChoice = enabled;
      });

  Future<(List<WatchProvider>, List<WatchProvider>)?> _loadServices(
      int id) async {
    try {
      return await (
        service.providers(id),
        _hasProviderDraft
            ? Future.value(<WatchProvider>[])
            : service.savedProviders(userId)
      ).wait;
    } catch (_) {
      // Missing saved choices are unknown, never an instruction to clear them.
      return null;
    }
  }

  Future<void> _showCountry(Country? country, int revision,
      {Future<(List<WatchProvider>, List<WatchProvider>)?>? pending}) async {
    final selection = _selectionRevision;
    _update(() {
      _country = country;
      _loading = false;
      _servicesLoading = country != null;
      _servicesUnavailable = false;
      _providers = [];
      _filtered = null;
    });
    if (country == null) return;
    final services = await (pending ?? _loadServices(country.id));
    if (!active || revision != _loadRevision) return;
    _update(() {
      _servicesLoading = false;
      _servicesUnavailable = services == null;
      if (services == null) return;
      final (providers, saved) = services;
      _providers = providers;
      _filtered = null;
      if (providers.isEmpty) return;
      if (!_hasProviderDraft && selection == _selectionRevision) {
        _selectedProviders.addAll(saved.map((p) => p.id));
      }
      _hasProviderDraft = true;
      final available = providers.map((p) => p.id).toSet();
      _selectedProviders.retainAll(available);
      if (_selectedProviders.isEmpty && availabilityAlertsChoice == true) {
        availabilityAlertsChoice = null;
      }
    });
  }

  Future<void> load() async {
    if (!active || _busy) return;
    final revision = ++_loadRevision;
    final selectedId = _country?.id ?? countryId;
    _update(() {
      _loading = true;
      _error = null;
    });
    try {
      // A known account country lets the two catalogue reads run in parallel.
      final countriesRequest = service.countries();
      final pending = selectedId == null ? null : _loadServices(selectedId);
      final countries = await countriesRequest;
      if (!active || revision != _loadRevision) return;
      if (countries.isEmpty) throw StateError('Empty country list');
      _countries = countries;
      final country = signupCountry(countries,
          selectedId: selectedId, deviceRegion: deviceRegion);
      await _showCountry(country, revision, pending: pending);
    } catch (_) {
      if (revision == _loadRevision) {
        _update(() {
          _loading = false;
          _servicesLoading = false;
          _error = 'Couldn’t load countries. Retry or skip for now.';
        });
      }
    }
  }

  Future<void> persistWatching() async {
    if (!active || _country == null) return;
    if (countryOnly) {
      await service.saveCountry(userId, _country!);
      if (active) _saved = true;
      return;
    }
    if (availabilityAlertsChoice == true && _selectedProviders.isEmpty) {
      throw StateError(
          'Choose at least one service for watchlist alerts, or turn alerts off.');
    }
    await service.saveWatching(userId, _country!, Set.of(_selectedProviders));
    if (!active) return;
    _saved = true;
    final choice = availabilityAlertsChoice;
    if (choice == null) return;
    await service.saveAvailabilityAlerts(choice);
    if (!active) return;
    if (choice) {
      try {
        await service.enableAvailabilityPush();
      } catch (_) {}
    }
    if (active) availabilityAlertsChoice = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _loadRevision++;
    super.dispose();
  }
}
