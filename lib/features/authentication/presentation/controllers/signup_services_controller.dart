import 'dart:collection';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/models/country.dart';
import 'package:flixie_app/models/watch_provider.dart';
import '../../data/setup_service.dart';

/// Optional country, services and availability choices for one signup account.
class SignupServicesController extends ChangeNotifier {
  SignupServicesController(
      {required this.service,
      required this.userId,
      required this.countryId,
      required this.isCurrentUser});
  final SetupService service;
  final String userId;
  final int? countryId;
  final bool Function() isCurrentUser;
  bool _disposed = false, _busy = false, _loading = true;
  int _loadRevision = 0, _selectionRevision = 0;
  String? _error;
  String _providerQuery = '';
  List<Country> _countries = [];
  Country? _country;
  List<WatchProvider> _providers = [];
  final Set<int> _selectedProviders = {};
  bool? availabilityAlertsChoice;

  bool get active => !_disposed && isCurrentUser();
  bool get busy => _busy;
  bool get loading => _loading;
  String? get error => _error;
  Country? get country => _country;
  List<Country> get countries => UnmodifiableListView(_countries);
  List<WatchProvider> get providers => UnmodifiableListView(_providers);
  Set<int> get selectedProviders => UnmodifiableSetView(_selectedProviders);
  List<WatchProvider> get visibleProviders =>
      setupProviders(_providers, query: _providerQuery);

  void _update(VoidCallback change) {
    if (!active) return;
    change();
    notifyListeners();
  }

  void setBusy(bool value) => _update(() => _busy = value);
  void changeProviderQuery(String value) =>
      _update(() => _providerQuery = value);
  void chooseCountry(Country value) => _update(() {
        if (_busy) return;
        _selectionRevision++;
        _country = value;
        _providerQuery = '';
        _selectedProviders
            .removeWhere((id) => !_providers.any((p) => p.id == id));
      });
  void selectProvider(int id, bool selected) => _update(() {
        if (_busy) return;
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

  Future<void> load() async {
    if (!active) return;
    final revision = ++_loadRevision, selection = _selectionRevision;
    bool current() => active && revision == _loadRevision;
    _update(() {
      _loading = true;
      _error = null;
    });
    try {
      final countries = await service.countries();
      if (!current()) return;
      final providers = await service.providers();
      if (!current()) return;
      final saved = await service.savedProviders(userId);
      if (!current()) return;
      _update(() {
        _countries = countries;
        _providers = providers;
        final selectedCountry = _country?.id ?? countryId;
        _country = countries.where((c) => c.id == selectedCountry).firstOrNull;
        if (selection == _selectionRevision) {
          _selectedProviders
            ..clear()
            ..addAll(saved.map((p) => p.id));
        }
      });
    } catch (_) {
      if (current()) {
        _update(() => _error =
            'Couldn’t load your services. Retry, or choose them later.');
      }
    } finally {
      if (current()) _update(() => _loading = false);
    }
  }

  Future<void> persistWatching() async {
    if (!active || _country == null) return;
    if (availabilityAlertsChoice == true && _selectedProviders.isEmpty) {
      throw StateError(
          'Choose at least one service for watchlist alerts, or turn alerts off.');
    }
    await service.saveWatching(userId, _country!, Set.of(_selectedProviders));
    if (!active) return;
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
