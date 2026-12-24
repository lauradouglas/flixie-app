import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/watchlist/data/watchlist_batches.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watch_provider.dart';
import '../../data/offline_library_store.dart';
import '../../data/offline_library_data_service.dart';
import '../../data/offline_poster_store.dart';
import '../../models/offline_library_snapshot.dart';

/// Owns the read-only device copy; it never changes authentication or sends a
/// save/log request. Firebase identity and API environment must both match.
class OfflineLibraryController extends ChangeNotifier
    with WidgetsBindingObserver {
  OfflineLibraryController(
      {required this.currentIdentity,
      OfflineLibraryStore? store,
      OfflinePosterStore? posters,
      this.service = const OfflineLibraryDataService(),
      this.scope = ApiClient.baseUrl,
      this.debounce = const Duration(seconds: 2)})
      : store = store ?? OfflineLibraryStore(),
        posters = posters ?? OfflinePosterStore() {
    WidgetsBinding.instance.addObserver(this);
  }
  final String? Function() currentIdentity;
  final OfflineLibraryStore store;
  final OfflinePosterStore posters;
  final OfflineLibraryDataService service;
  final String scope;
  final Duration debounce;
  AuthProvider? _auth;
  String? _identity;
  OfflineLibrarySnapshot? _snapshot;
  Timer? _timer;
  int _generation = 0, _writeRevision = 0;
  int? _signature, _savedSignature, _diaryActivity, _watchlistActivity;
  Future<void>? _restoration;
  bool _disposed = false, _foreground = true, _suspended = false;
  bool syncing = false;
  bool restoring = false;
  String? notice;
  int providersDone = 0, providersTotal = 0;
  Map<String, Object> _providerSources = {};
  OfflineLibrarySnapshot? get snapshot => _owns(_generation) &&
          (_auth?.dbUser == null || _auth!.dbUser!.id == _snapshot?.userId)
      ? _snapshot
      : null;
  bool get canRefresh =>
      _auth?.status == AuthStatus.authenticated &&
      _auth?.termsVerified == true &&
      _owns(_generation);
  bool _owns(int generation) =>
      !_disposed &&
      generation == _generation &&
      _identity != null &&
      _identity == currentIdentity() &&
      _auth?.status != AuthStatus.unauthenticated;
  void _changed() {
    if (!_disposed) notifyListeners();
  }

  void sync(AuthProvider auth) {
    _auth = auth;
    final identity =
        auth.status == AuthStatus.unauthenticated ? null : currentIdentity();
    if (_identity != identity) {
      final previous = _identity;
      _identity = identity;
      final generation = ++_generation;
      _writeRevision++;
      _timer?.cancel();
      _snapshot = null;
      _signature = null;
      _savedSignature = null;
      _restoration = null;
      _diaryActivity = null;
      _watchlistActivity = null;
      _providerSources.clear();
      _suspended = false;
      syncing = false;
      restoring = identity != null;
      notice = null;
      if (previous != null) {
        unawaited(store.clear(scope, previous).catchError((Object _) {}));
      }
      if (identity != null) {
        _restoration = _restore(identity, generation);
      }
      scheduleMicrotask(_changed);
    }
    final user = auth.dbUser;
    if (!canRefresh || user == null || _suspended) return;
    int offers(Map<int, List<WatchProvider>> values) =>
        Object.hashAllUnordered(values.entries
            .map((e) => Object.hash(e.key, identityHashCode(e.value))));
    final signature = Object.hash(
        user.id,
        user.movieWatchlist,
        user.showWatchlist,
        auth.revisionFor(ActivityArea.watchlist),
        auth.revisionFor(ActivityArea.diary),
        user.watchProviderRegion,
        auth.cachedWatchProviderRegion,
        offers(auth.cachedWatchProvidersByMovieId),
        offers(auth.cachedWatchProvidersByShowId),
        Object.hashAllUnordered(
            auth.cachedUserWatchProviderIds ?? const <int>{}));
    if (signature == _signature) return;
    _signature = signature;
    _timer?.cancel();
    _timer = Timer(debounce, _automatic);
  }

  Future<void> _restore(String identity, int generation) async {
    final saved = await store.read(scope, identity);
    if (!_owns(generation)) return;
    _snapshot ??= saved;
    restoring = false;
    _changed();
  }

  Future<bool> _save(OfflineLibrarySnapshot next, bool Function() valid) async {
    final revision = ++_writeRevision;
    bool current() => revision == _writeRevision && valid();
    await store.write(next, isCurrent: current);
    if (!current()) return false;
    _snapshot = next;
    _changed();
    return true;
  }

  // Auth replaces library collections. A fresh profile can also return
  // equivalent rows with new identities, so compare the saved fields before
  // persisting a second copy with a misleading new timestamp.
  bool _sameTitles(List<OfflineSavedTitle> a, List<OfflineSavedTitle> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      final x = a[i], y = b[i];
      if (x.id != y.id ||
          x.isShow != y.isShow ||
          x.title != y.title ||
          x.posterPath != y.posterPath ||
          x.releaseDate != y.releaseDate ||
          !listEquals(x.genres, y.genres)) {
        return false;
      }
    }
    return true;
  }

  OfflineLibrarySnapshot _capture(User user, Map<String, Object> sources) {
    final previous = snapshot;
    final auth = _auth!;
    final region = user.watchProviderRegion;
    final titles = OfflineSavedTitle.fromUser(user);
    final sameRegion = previous?.region == region;
    final keys = titles.map((e) => e.key).toSet();
    final availability = <String, OfflineAvailability>{
      if (sameRegion)
        for (final e in previous!.availability.entries)
          if (keys.contains(e.key) && e.value.region == region) e.key: e.value,
    };
    var changed =
        !sameRegion || availability.length != previous!.availability.length;
    if (auth.cachedWatchProviderRegion == region) {
      void merge(String type, Map<int, List<WatchProvider>> offers) {
        for (final entry in offers.entries) {
          final key = '$type:${entry.key}';
          if (!keys.contains(key)) continue;
          sources[key] = entry.value;
          if (identical(_providerSources[key], entry.value) &&
              availability.containsKey(key)) {
            continue;
          }
          availability[key] = OfflineAvailability(
              region: region,
              savedAt: DateTime.now(),
              offers: List.unmodifiable(entry.value));
          changed = true;
        }
      }

      merge('movie', auth.cachedWatchProvidersByMovieId);
      merge('show', auth.cachedWatchProvidersByShowId);
    }
    final selected = auth.cachedUserWatchProviderIds ??
        previous?.selectedProviderIds ??
        const <int>{};
    if (!changed &&
        previous != null &&
        setEquals(previous.selectedProviderIds, selected) &&
        _sameTitles(previous.titles, titles)) {
      return previous;
    }
    return OfflineLibrarySnapshot(
        identity: _identity!,
        scope: scope,
        userId: user.id,
        region: region,
        savedAt: DateTime.now(),
        titles: List.unmodifiable(titles),
        diary: previous?.diary ?? const [],
        externalCompanionNames: previous?.externalCompanionNames ?? const {},
        diarySavedAt: previous?.diarySavedAt,
        diaryCheckpoint: previous?.diaryCheckpoint,
        diaryReconciledAt: previous?.diaryReconciledAt,
        availability: Map.unmodifiable(availability),
        selectedProviderIds: Set.unmodifiable(selected));
  }

  Future<void> _automatic() async {
    if (!canRefresh || !_foreground || _suspended || syncing) return;
    final auth = _auth!;
    final user = auth.dbUser;
    if (user == null) return;
    await _restoration;
    if (!canRefresh ||
        !_foreground ||
        _suspended ||
        syncing ||
        auth.dbUser != user) {
      return;
    }
    // A preview by itself must never start an unbounded first-launch sync.
    // Existing saved copies still follow local activity and expiry, even
    // when this session hasn't visited a library-dependent screen.
    if (!user.hasLibrarySnapshot) {
      final edited = !auth.activityIncludesRefreshedProfile &&
          (auth.revisionFor(ActivityArea.watchlist) > 0 ||
              auth.revisionFor(ActivityArea.diary) > 0);
      if (snapshot == null && !edited) return;
      if (_savedSignature == null &&
          !edited &&
          snapshot?.region == user.watchProviderRegion &&
          snapshot?.diarySavedAt != null &&
          DateTime.now().difference(snapshot!.diarySavedAt!) <
              const Duration(hours: 6)) {
        _watchlistActivity = auth.revisionFor(ActivityArea.watchlist);
        _diaryActivity = auth.revisionFor(ActivityArea.diary);
        _savedSignature = _signature;
      }
    }
    final last = snapshot?.diarySavedAt;
    final expired = last == null ||
        DateTime.now().difference(last) > const Duration(hours: 6);
    final needsDiary =
        expired || _diaryActivity != auth.revisionFor(ActivityArea.diary);
    if (!needsDiary && _savedSignature == _signature) return;
    await _refresh(
        includeDiary: needsDiary,
        compareDiary: needsDiary &&
            !expired &&
            _diaryActivity != null &&
            auth.activityIncludesRefreshedProfile,
        includeProviders: needsDiary ||
            _watchlistActivity != auth.revisionFor(ActivityArea.watchlist) ||
            snapshot?.region != user.watchProviderRegion,
        providerLimit: 20);
  }

  Future<void> refresh({bool includeProviders = true, int? providerLimit}) =>
      _refresh(
          includeDiary: true,
          includeProviders: includeProviders,
          providerLimit: providerLimit);

  Future<void> _refresh(
      {required bool includeDiary,
      bool compareDiary = false,
      required bool includeProviders,
      int? providerLimit}) async {
    if (!canRefresh || syncing || !_foreground) return;
    _suspended = false;
    final generation = _generation, auth = _auth!;
    final initialSignature = _signature;
    syncing = true;
    notice = null;
    providersDone = 0;
    providersTotal = 0;
    _changed();
    try {
      await _restoration;
      final account = auth.dbUser;
      if (!_owns(generation) || account == null) return;
      final diaryRevision = auth.revisionFor(ActivityArea.diary);
      final watchlistRevision = auth.revisionFor(ActivityArea.watchlist);
      final region = account.watchProviderRegion;
      final signature = _signature;
      bool valid() =>
          _owns(generation) &&
          canRefresh &&
          auth.dbUser?.id == account.id &&
          auth.dbUser?.watchProviderRegion == region &&
          auth.revisionFor(ActivityArea.diary) == diaryRevision &&
          auth.revisionFor(ActivityArea.watchlist) == watchlistRevision;
      bool current() => valid() && _foreground;
      if (!current()) return;
      // Offline needs saved titles, never all favourites, history and genres.
      var user = account;
      if (!account.hasLibrarySnapshot) {
        try {
          user = await service.savedTitles(account, current: current);
        } catch (_) {
          // Cancellation during a page read isn't a failed offline sync.
          if (!current()) return;
          rethrow;
        }
      }
      if (!current() || user.id != account.id) return;
      final sources = <String, Object>{};
      var next = _capture(user, sources);
      var freshDiary = false;
      if (includeDiary) {
        try {
          final update = await service.diary(user.id, next, current: current);
          if (!current()) return;
          final sameCopy = identical(next.diary, update.entries);
          final entries = sameCopy
              ? next.diary
              : List<MovieWatchEntry>.unmodifiable(update.entries
                  .where((e) => e.userId == user.id && !e.removed));
          // A recovered session bumps every revision, even without an edit.
          // Check remote changes (including notes and deletions) off the UI
          // isolate, without rewriting an identical copy or changing its age.
          final unchanged = compareDiary &&
              (sameCopy ||
                  next.diary.length == entries.length &&
                      await compute(sameDiaryEntries, (next.diary, entries),
                          debugLabel: 'Offline diary comparison'));
          if (!current()) return;
          if (!unchanged) {
            final now = DateTime.now();
            next = next.copyWith(
                savedAt: now,
                diary: entries,
                diarySavedAt: now,
                diaryCheckpoint: update.checkpoint,
                diaryReconciledAt:
                    update.complete ? now : next.diaryReconciledAt);
          }
          freshDiary = true;
        } catch (_) {
          if (!current()) return;
          notice =
              'The diary couldn’t refresh. The previous diary copy is kept.';
        }
      }

      // Keep a durable copy even when the next network read fails or the app
      // closes partway through a long manual scan.
      if (!identical(next, snapshot) && !await _save(next, valid)) return;
      if (!valid()) return;
      _providerSources = sources;
      _savedSignature = signature;
      _watchlistActivity = watchlistRevision;
      if (freshDiary) _diaryActivity = diaryRevision;
      if (includeProviders && current()) {
        await _prepareProviders(next, providerLimit, valid);
      }
      if (!current()) return;
      final saved = snapshot!;
      unawaited(posters.warm([
        ...saved.titles.take(100).map((e) => e.posterPath),
        ...saved.diary.take(100).map((e) => e.movie?.posterPath),
      ], current));
    } catch (_) {
      if (_owns(generation)) {
        notice = 'Couldn’t update the saved copy. Try again when connected.';
      }
    } finally {
      if (_owns(generation)) {
        syncing = false;
        _changed();
        if (initialSignature != _signature && !_suspended && _foreground) {
          _timer?.cancel();
          _timer = Timer(debounce, _automatic);
        }
      }
    }
  }

  Future<void> _prepareProviders(
      OfflineLibrarySnapshot saved, int? limit, bool Function() valid) async {
    final previousIds = _auth!.cachedUserWatchProviderIds;
    final selected = await service.selectedProviders(saved.userId);
    if (!valid() || !_foreground) return;
    final selectedIds = selected.map((e) => e.id).toSet();
    final now = DateTime.now();
    final titles = limit == null
        ? saved.titles
        : saved.titles
            .where((title) {
              final offer = saved.availability[title.key];
              return offer == null ||
                  now.difference(offer.savedAt) > const Duration(days: 1);
            })
            .take(limit)
            .toList(growable: false);
    providersTotal = titles.length;
    final updates = <String, OfflineAvailability>{};
    for (var i = 0; i < titles.length; i += watchlistBatchSize) {
      if (!valid() || !_foreground) break;
      final page = titles.skip(i).take(watchlistBatchSize).toList();
      Map<String, List<WatchProvider>> results;
      try {
        results = await service
            .providers(page, saved.region)
            .timeout(const Duration(seconds: 12));
      } catch (_) {
        results = const {};
      }
      if (!valid()) return;
      if (!_foreground) break;
      final savedAt = DateTime.now();
      for (final title in page) {
        final offers = results[title.key];
        if (offers == null) continue;
        updates[title.key] = OfflineAvailability(
            region: saved.region,
            savedAt: savedAt,
            offers: List.unmodifiable(offers));
      }
      providersDone += page.length;
      _changed();
      if (page.any((title) => !results.containsKey(title.key))) {
        notice =
            'Some provider details couldn’t update. Existing details are kept.';
        break;
      }
    }
    if (!valid()) return;
    final currentIds = _auth!.cachedUserWatchProviderIds;
    final ids = currentIds != null && !setEquals(currentIds, previousIds)
        ? currentIds
        : selectedIds;
    if (updates.isEmpty && setEquals(ids, saved.selectedProviderIds)) return;
    // Merge confirmed results once, including any completed pages when a later
    // page fails. A missing title never replaces a previously confirmed offer.
    await _save(
        saved.copyWith(
            selectedProviderIds: Set.unmodifiable(ids),
            availability:
                Map.unmodifiable({...saved.availability, ...updates})),
        valid);
  }

  Future<void> clear() async {
    final identity = _identity;
    if (identity == null) return;
    _timer?.cancel();
    _suspended = true;
    _writeRevision++;
    _generation++;
    _providerSources.clear();
    _savedSignature = null;
    _snapshot = null;
    syncing = false;
    restoring = false;
    _changed();
    try {
      await store.clear(scope, identity);
      await posters.clear();
    } catch (_) {
      notice = 'Couldn’t clear the saved files. Please try again.';
      _changed();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _timer?.cancel();
    if (_foreground && !_suspended) _timer = Timer(debounce, _automatic);
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
