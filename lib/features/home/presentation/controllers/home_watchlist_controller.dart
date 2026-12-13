import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/auth/startup_trace.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../data/home_watchlist_data_service.dart';
import '../../models/home_watchlist_pick.dart';
import '../home_personal_selection.dart';
import '../home_watchlist_selection.dart';

/// Bounded Home enrichment. Never delays Home's initial reveal.
class HomeWatchlistController extends ChangeNotifier {
  HomeWatchlistController({
    HomeWatchlistDataService service = const HomeWatchlistDataService(),
    DateTime Function()? now,
  })  : _service = service,
        _now = now ?? DateTime.now;

  final HomeWatchlistDataService _service;
  final DateTime Function() _now;
  List<HomeWatchlistPick> picks = const [];
  List<WatchlistMovieDetails> _saved = const [];
  Set<int>? _selected;
  String? _key, _owner;
  String _region = 'GB';
  bool loading = false, checked = false;
  bool _disposed = false, _active = true;
  int _generation = 0;

  /// Called during build: clear invalid context synchronously, fetch afterward.
  void sync(User? user, Set<int>? providers, {int activityVersion = 0}) {
    final saved =
        user == null ? <WatchlistMovieDetails>[] : homeSavedFilms(user);
    final ids = providers?.toList();
    ids?.sort();
    final region = user?.watchProviderRegion ?? 'GB';
    final key = jsonEncode([
      user?.id,
      region,
      user?.hasLibrarySnapshot,
      ids,
      activityVersion,
      for (final m in saved) [m.id, m.title, m.posterPath, m.releaseDate],
    ]);
    if (_key == key) return;
    final sameContext = _owner == user?.id &&
        _region == region &&
        setEquals(_selected, providers);
    _key = key;
    _generation++;
    _owner = user?.id;
    _region = region;
    _saved = saved;
    _selected = providers == null ? null : {...providers};
    // Keep valid posters during refresh, but never retain another account's,
    // country's or service selection's availability labels.
    final savedIds = saved.map((m) => m.id).toSet();
    picks = sameContext
        ? picks.where((p) => savedIds.contains(p.movie.id)).toList()
        : const [];
    checked = false;
    loading = user != null && saved.isNotEmpty;
    if (loading && _active) _schedule();
  }

  void setActive(bool value) {
    if (_active == value) return;
    _active = value;
    if (!value) {
      _generation++;
      loading = false;
    } else if (!checked && _saved.isNotEmpty) {
      loading = true;
      _schedule();
    }
  }

  void _schedule() {
    final generation = _generation;
    scheduleMicrotask(() {
      if (_current(generation)) unawaited(refresh());
    });
  }

  bool _current(int generation) =>
      !_disposed && _active && generation == _generation;

  Future<void> refresh() async {
    if (_disposed || !_active || _owner == null || _saved.isEmpty) return;
    final generation = ++_generation;
    final owner = _owner!, region = _region, saved = _saved;
    loading = true;
    notifyListeners();
    var selected = _selected;
    if (selected == null) {
      try {
        selected = await _service
            .selectedProviders(owner)
            .timeout(const Duration(seconds: 4));
      } catch (_) {
        selected = {};
      }
      if (!_current(generation)) return;
    }
    final candidates = homeWatchlistCandidates(saved, now: _now());
    final evidence = <int, HomeWatchlistEvidence>{};
    var scanning = true;
    void publish() {
      if (!scanning || !_current(generation)) return;
      final ready = selectHomeWatchlistPicks(saved, evidence,
          selectedProviders: selected!, now: _now());
      if (ready.isEmpty) return;
      final first = picks.isEmpty;
      picks = List.unmodifiable(ready);
      if (first) StartupTrace.mark('home-watchlist-first-picks');
      notifyListeners();
    }

    Future<void> scan() async {
      for (var start = 0; start < candidates.length; start += 3) {
        if (!scanning || !_current(generation)) return;
        await Future.wait(candidates.skip(start).take(3).map((movie) async {
          try {
            final data = await _service.evidence(movie.id, region);
            if (scanning && _current(generation)) {
              evidence[movie.id] = data;
              publish();
            }
          } catch (_) {
            // Unknown is not proof of either availability or unavailability.
          }
        }));
      }
    }

    try {
      await StartupTrace.run('home-watchlist-enrichment',
          () => scan().timeout(const Duration(seconds: 8)));
    } on TimeoutException {
      // Publish completed lookups; do not leave the rail in an endless shimmer.
    } finally {
      scanning = false;
    }
    if (!_current(generation)) return;
    picks = List.unmodifiable(selectHomeWatchlistPicks(saved, evidence,
        selectedProviders: selected, now: _now()));
    loading = false;
    checked = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
