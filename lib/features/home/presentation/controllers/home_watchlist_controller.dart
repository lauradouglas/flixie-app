import 'dart:async';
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
  bool get hasSavedFilms => _saved.isNotEmpty;
  Set<int>? _selected;
  String? _owner;
  Object? _movies, _watched;
  bool? _hasLibrary;
  String _region = 'GB';
  bool loading = false, checked = false;
  bool _disposed = false, _active = true;
  int _generation = 0;
  ({int generation, Future<void> request})? _pending;

  // Auth replaces immutable library lists on edits. Unrelated notifications
  // keep those references, avoiding a walk through the library during build.
  void sync(User? user, Set<int>? providers) {
    final region = user?.watchProviderRegion ?? 'GB';
    final sameContext = _owner == user?.id &&
        _region == region &&
        setEquals(_selected, providers);
    if (sameContext &&
        identical(_movies, user?.movieWatchlist) &&
        identical(_watched, user?.watchedMovies) &&
        _hasLibrary == user?.hasLibrarySnapshot) {
      return;
    }
    _movies = user?.movieWatchlist;
    _watched = user?.watchedMovies;
    _hasLibrary = user?.hasLibrarySnapshot;
    final saved =
        user == null ? <WatchlistMovieDetails>[] : homeSavedFilms(user);
    if (sameContext &&
        listEquals(saved.map((m) => m.id).toList(),
            _saved.map((m) => m.id).toList()) &&
        saved.indexed.every((pair) {
          final previous = _saved[pair.$1], movie = pair.$2;
          return previous.title == movie.title &&
              previous.posterPath == movie.posterPath &&
              previous.releaseDate == movie.releaseDate;
        })) {
      return;
    }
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

  Future<void> refresh() {
    if (_disposed || !_active || _owner == null || _saved.isEmpty) {
      return Future.value();
    }
    // A second pull can arrive while the previous batch is still running.
    // Account, library, region and provider changes invalidate the generation.
    final pending = _pending;
    if (pending != null && pending.generation == _generation) {
      return pending.request;
    }
    final generation = ++_generation;
    final request = _load(generation).whenComplete(() {
      if (_pending?.generation == generation) _pending = null;
    });
    _pending = (generation: generation, request: request);
    return request;
  }

  Future<void> _load(int generation) async {
    final owner = _owner!, region = _region, saved = _saved;
    loading = true;
    notifyListeners();
    final now = _now();
    final candidates = homeWatchlistCandidates(saved, now: now);
    final ids = candidates.map((movie) => movie.id).toList();
    try {
      if (ids.isNotEmpty) {
        final data = await StartupTrace.run(
            'home-watchlist-enrichment',
            () => _service
                .load(owner, region, ids)
                .timeout(const Duration(seconds: 8)));
        if (!_current(generation)) return;
        final first = picks.isEmpty;
        final wanted = ids.toSet();
        picks = List.unmodifiable(selectHomeWatchlistPicks(
            saved.where((m) => wanted.contains(m.id)).toList(), data.evidence,
            selectedProviders: _selected ?? data.providers, now: now));
        if (first && picks.isNotEmpty) {
          StartupTrace.mark('home-watchlist-first-picks');
        }
      }
    } catch (_) {
      if (!_current(generation)) return;
      // A failed batch cannot substantiate a regional availability claim.
      picks = const [];
    }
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
