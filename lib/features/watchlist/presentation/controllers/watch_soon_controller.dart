import 'dart:async';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/widgets.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/startup_trace.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../data/watch_soon_service.dart';
import '../../data/watch_soon_store.dart';

/// One private priority collection shared by Home, Watchlist and title actions.
class WatchSoonController extends ChangeNotifier with WidgetsBindingObserver {
  WatchSoonController({
    WatchSoonService service = const WatchSoonService(),
    WatchSoonStore store = const WatchSoonStore(),
    String scope = ApiClient.baseUrl,
  })  : _service = service,
        _store = store,
        _scope = scope {
    WidgetsBinding.instance.addObserver(this);
  }
  final WatchSoonService _service;
  final WatchSoonStore _store;
  final String _scope;
  String? _owner;
  Set<int>? _savedFilmIds;
  int _generation = 0, _revision = 0, _activity = -1;
  bool _disposed = false, _activated = false, loaded = false, loading = false;
  bool _refreshPending = false;
  bool _networkResolved = false;
  String? error;
  List<WatchlistMovieDetails> _items = [];
  List<WatchlistMovieDetails> get items => List.unmodifiable(_items);
  final Set<int> _saving = {};
  bool contains(int id) => _items.any((m) => m.id == id);
  bool saving(int id) => _saving.contains(id);

  /// The successful watch transaction already cleared this server priority.
  /// Reject any older in-flight read before publishing the local outcome.
  void watchLogged(int id) {
    if (_disposed) return;
    _revision++;
    _items.removeWhere((movie) => movie.id == id);
    _persist();
    _notify();
  }

  void syncUser(String? owner, int activity, {Set<int>? savedFilmIds}) {
    if (_owner == owner) {
      if (savedFilmIds != null && !setEquals(_savedFilmIds, savedFilmIds)) {
        _savedFilmIds = {...savedFilmIds};
        final length = _items.length;
        _items.removeWhere((movie) => !savedFilmIds.contains(movie.id));
        if (_items.length != length) {
          _revision++;
          _persist();
          scheduleMicrotask(_notify);
        }
      }
      if (_activity != activity) {
        _activity = activity;
        _revision++;
        // Pending disk/network reads predate this mutation.
        // Capture the final revision after membership pruning too. An earlier
        // queued write may have been superseded by this same activity update.
        if (owner != null) _persist();
        if (_activated) scheduleMicrotask(refresh);
      }
      return;
    }
    final previous = _owner;
    _owner = owner;
    _savedFilmIds = savedFilmIds == null ? null : {...savedFilmIds};
    _activity = activity;
    _generation++;
    _revision++;
    _items = [];
    _saving.clear();
    loaded = loading = false;
    _refreshPending = false;
    _networkResolved = false;
    error = null;
    if (previous != null) unawaited(_store.clear(_scope, previous));
    final generation = _generation, revision = _revision;
    // Provider is updating; publish outside its build.
    scheduleMicrotask(() {
      if (!_current(generation)) return;
      _notify();
      if (owner == null) return;
      _activated = true;
      unawaited(_restore(generation, revision, owner));
      // An eager Home activation may already have started this same read.
      if (!loading && !_networkResolved) unawaited(refresh());
    });
  }

  Future<void> _restore(int generation, int revision, String owner) async {
    final items = await StartupTrace.run(
        'watch-soon-cache', () => _store.read(_scope, owner));
    if (!_current(generation) ||
        revision != _revision ||
        _networkResolved ||
        items == null) {
      return;
    }
    _items = items
        .where((movie) => _savedFilmIds?.contains(movie.id) ?? true)
        .toList();
    loaded = true;
    StartupTrace.mark('watch-soon-data-ready', {'source': 'cache'});
    _notify();
  }

  void _persist() {
    final owner = _owner;
    if (owner == null) return;
    final generation = _generation, revision = _revision;
    if (!loaded) {
      unawaited(_store.clear(_scope, owner));
      return;
    }
    unawaited(_store.write(_scope, owner, [..._items],
        isCurrent: () => _current(generation) && revision == _revision));
  }

  void activate() {
    _activated = true;
    if (!loaded && !loading) unawaited(refresh());
  }

  Future<void> refresh() async {
    if (_disposed || _owner == null) return;
    if (loading || _saving.isNotEmpty) {
      _refreshPending = true;
      return;
    }
    _refreshPending = false;
    final generation = _generation, revision = _revision;
    loading = true;
    error = null;
    _notify();
    try {
      final result = await StartupTrace.run('watch-soon-read', _service.load);
      if (!_current(generation)) return;
      if (revision != _revision) {
        _refreshPending = true;
        return;
      }
      _items = List.of(result);
      loaded = true;
      _networkResolved = true;
      _persist();
      StartupTrace.mark('watch-soon-data-ready', {'source': 'network'});
    } catch (failure) {
      if (_current(generation) && revision == _revision) {
        if (failure is ApiException &&
            [401, 403].contains(failure.statusCode)) {
          _networkResolved = true;
          _items = [];
          loaded = true;
          unawaited(_store.clear(_scope, _owner!));
        }
        error = 'Watch soon couldn’t refresh.';
      }
    } finally {
      if (_current(generation)) {
        loading = false;
        _notify();
        _flushRefresh();
      }
    }
  }

  Future<bool> set(WatchlistMovieDetails movie, bool enabled) async {
    if (_disposed || _owner == null || !_saving.add(movie.id)) return false;
    final generation = _generation;
    _revision++;
    _notify();
    try {
      await _service.set(movie.id, enabled);
      if (!_current(generation)) return false;
      _items.removeWhere((m) => m.id == movie.id);
      if (enabled) _items.insert(0, movie);
      // A successful mutation before the initial read cannot create a complete
      // collection snapshot. Persist only a previously resolved collection.
      _persist();
      error = null;
      return true;
    } catch (_) {
      if (_current(generation)) error = 'Couldn’t save Watch soon. Try again.';
      return false;
    } finally {
      if (_current(generation)) {
        _saving.remove(movie.id);
        _notify();
        _flushRefresh();
      }
    }
  }

  void _flushRefresh() {
    if (_refreshPending && !loading && _saving.isEmpty) {
      scheduleMicrotask(refresh);
    }
  }

  bool _current(int generation) => !_disposed && generation == _generation;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _activated) unawaited(refresh());
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
