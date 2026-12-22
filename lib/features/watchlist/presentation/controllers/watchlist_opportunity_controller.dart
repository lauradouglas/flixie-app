import 'package:flixie_app/core/utils/app_logger.dart';
import 'dart:async';
import 'dart:collection';
import 'package:flutter/foundation.dart';
import '../../data/watchlist_batches.dart';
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
  Map<int, WatchlistOpportunity> get items => UnmodifiableMapView(_items);
  Set<int> _ids = const {};
  Set<int>? _providers;
  final _pending = <int>{};
  final _errors = <int>{};
  String? _owner;
  bool requested = false;
  Future<void>? _inFlight;
  int _generation = 0;
  bool _disposed = false, loading = false;
  bool get failed => _errors.isNotEmpty;
  bool servicesConfigured = true;
  String region = 'GB';

  void sync(String? owner, Iterable<int> ids, String region,
      Iterable<int>? providers) {
    // The screen passes the same immutable view until membership changes.
    final next = owner == null
        ? const <int>{}
        : ids is UnmodifiableSetView<int>
            ? ids
            : ids.toSet();
    final services = providers?.toSet();
    final reset = owner != _owner ||
        region != this.region ||
        !setEquals(services, _providers);
    if (!reset && setEquals(_ids, next)) return;
    if (reset) {
      _generation++;
      _inFlight = null;
      loading = false;
      requested = requested && owner != null && owner == _owner;
      _owner = owner;
      _providers = services;
      this.region = region;
      servicesConfigured = services?.isNotEmpty ?? true;
      _items.clear();
      _errors.clear();
      _pending.clear();
      _ids = const {};
    }
    _items.removeWhere((id, _) => !next.contains(id));
    _errors.retainAll(next);
    _pending.retainAll(next);
    if (requested) _pending.addAll(next.difference(_ids));
    _ids = next;
    if (requested) unawaited(_drain());
  }

  Future<void> ensureLoaded() =>
      requested ? _inFlight ?? Future.value() : refresh();

  Future<void> refreshIfRequested() => requested ? refresh() : Future.value();

  Future<void> refresh() {
    if (_inFlight != null) return _inFlight!;
    requested = true;
    _errors.clear();
    _items.clear();
    _pending.addAll(_ids);
    return _drain();
  }

  Future<void> _drain() {
    if (_inFlight != null) return _inFlight!;
    final generation = _generation;
    loading = _pending.isNotEmpty;
    // sync can run during a widget build. Defer notifications until it exits.
    return _inFlight = Future.microtask(() async {
      if (!_current(generation)) return;
      _notify();
      while (_current(generation) && _pending.isNotEmpty) {
        // Bound concurrency and let edits update the remaining queue.
        final wave = _pending.take(2 * watchlistBatchSize).toList();
        _pending.removeAll(wave);
        await Future.wait([
          _check(wave.take(watchlistBatchSize).toList(), generation),
          if (wave.length > watchlistBatchSize)
            _check(wave.sublist(watchlistBatchSize), generation),
        ]);
        if (_current(generation) && _pending.isNotEmpty) _notify();
      }
      if (!_current(generation)) return;
      _inFlight = null;
      loading = false;
      _notify();
    });
  }

  Future<void> _check(List<int> ids, int generation) async {
    // A removed and re-added film has a newer check waiting in the queue.
    bool current(int id) => _ids.contains(id) && !_pending.contains(id);
    try {
      final batch = await _service.load(ids);
      if (!_current(generation) || !ids.any(current)) return;
      if (batch.region != region) {
        _errors.addAll(ids.where(current));
        return;
      }
      servicesConfigured = batch.servicesConfigured;
      for (final item in batch.items) {
        if (ids.contains(item.movieId) && current(item.movieId)) {
          _items[item.movieId] = item;
        }
      }
      _errors.addAll(ids.where((id) => current(id) && !_items.containsKey(id)));
    } catch (error, stack) {
      if (!_current(generation)) return;
      _errors.addAll(ids.where(current));
      logger.w('Saved-film updates could not load.',
          error: error, stackTrace: stack);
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
