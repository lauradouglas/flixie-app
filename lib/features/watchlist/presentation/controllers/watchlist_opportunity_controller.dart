import 'package:flixie_app/core/utils/app_logger.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../data/watchlist_opportunity_service.dart';
import '../../models/watchlist_opportunity.dart';

/// Full-list checks start on demand and never block the saved-title list.
class WatchlistOpportunityController extends ChangeNotifier {
  WatchlistOpportunityController(
      {WatchlistOpportunityService service =
          const WatchlistOpportunityService()})
      : _service = service;
  final WatchlistOpportunityService _service;
  final Map<int, WatchlistOpportunity> _items = {};
  Map<int, WatchlistOpportunity> get items => Map.unmodifiable(_items);
  List<int> _ids = [];
  String? _key;
  String? _owner;
  bool requested = false;
  Future<void>? _inFlight;
  int _generation = 0;
  bool _disposed = false, loading = false, failed = false;
  bool servicesConfigured = true;
  String region = 'GB';
  void sync(String? owner, Iterable<int> ids, String region,
      Iterable<int>? providers) {
    final sorted = ids.toSet().toList()..sort();
    final services = providers?.toList();
    services?.sort();
    final key = jsonEncode([owner, sorted, region, services]);
    if (_key == key) return;
    final recheck = requested && owner != null && owner == _owner;
    _owner = owner;
    _key = key;
    _generation++;
    _ids = owner == null ? [] : sorted;
    this.region = region;
    _items.clear();
    failed = loading = false;
    servicesConfigured = services?.isNotEmpty ?? true;
    requested = recheck;
    _inFlight = null;
    final generation = _generation;
    scheduleMicrotask(() {
      if (recheck && _current(generation)) unawaited(refresh());
    });
  }

  Future<void> ensureLoaded() =>
      requested ? _inFlight ?? Future.value() : refresh();

  Future<void> refreshIfRequested() => requested ? refresh() : Future.value();

  Future<void> refresh() {
    if (_inFlight != null) return _inFlight!;
    requested = true;
    final future = _refresh();
    _inFlight = future;
    future.whenComplete(() {
      if (identical(_inFlight, future)) _inFlight = null;
    });
    return future;
  }

  Future<void> _refresh() async {
    final generation = ++_generation;
    loading = _ids.isNotEmpty;
    failed = false;
    _items.clear();
    _notify();
    for (var start = 0; start < _ids.length; start += 4) {
      if (!_current(generation)) return;
      final ids = _ids.skip(start).take(4).toList();
      try {
        final batch = await _service.load(ids);
        if (!_current(generation)) return;
        if (batch.region != region) {
          failed = true;
          break;
        }
        servicesConfigured = batch.servicesConfigured;
        for (final item in batch.items) {
          if (ids.contains(item.movieId)) _items[item.movieId] = item;
        }
      } catch (error, stack) {
        if (!_current(generation)) return;
        failed = true;
        logger.w('Saved-film updates could not load.',
            error: error, stackTrace: stack);
      }
      _notify();
    }
    if (_current(generation)) {
      loading = false;
      _notify();
    }
  }

  Set<int> matching(WatchlistOpportunityKind kind) => _items.values
      .where((item) => item.matches(kind))
      .map((item) => item.movieId)
      .toSet();
  bool complete(WatchlistOpportunityKind kind) =>
      requested &&
      !loading &&
      !failed &&
      _ids.every((id) => _items[id]?.checked(kind) == true);
  String count(WatchlistOpportunityKind kind) {
    if (!servicesConfigured && kind != WatchlistOpportunityKind.cinema) {
      return 'Set up';
    }
    final n = matching(kind).length;
    return complete(kind)
        ? '$n'
        : n > 0
            ? '$n+'
            : '…';
  }

  bool _current(int generation) => !_disposed && generation == _generation;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
