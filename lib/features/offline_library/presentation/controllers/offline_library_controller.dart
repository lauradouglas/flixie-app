import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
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
  int? _signature, _diaryActivity;
  bool _disposed = false, _foreground = true, _suspended = false;
  bool syncing = false;
  bool restoring = false;
  String? notice;
  int providersDone = 0, providersTotal = 0;
  final Map<int, Object> _providerSources = {};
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
      _diaryActivity = null;
      _providerSources.clear();
      _suspended = false;
      syncing = false;
      restoring = identity != null;
      notice = null;
      if (previous != null) {
        unawaited(store.clear(scope, previous).catchError((Object _) {}));
      }
      if (identity != null) {
        unawaited(_restore(identity, generation));
      }
      scheduleMicrotask(_changed);
    }
    final user = auth.dbUser;
    if (!canRefresh || user?.hasLibrarySnapshot != true || _suspended) return;
    final signature = Object.hash(
        user,
        auth.activityVersion,
        user!.watchProviderRegion,
        Object.hashAll(auth.cachedWatchProvidersByMovieId.entries
            .map((e) => Object.hash(e.key, identityHashCode(e.value)))),
        Object.hashAll(auth.cachedUserWatchProviderIds ?? const <int>{}));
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

  Future<void> _save(OfflineLibrarySnapshot next, int generation) async {
    final revision = ++_writeRevision;
    bool current() =>
        _owns(generation) && revision == _writeRevision && !_suspended;
    await store.write(next, isCurrent: current);
    if (!current()) return;
    _snapshot = next;
    _changed();
  }

  Future<void> _capture(User user, int generation) async {
    final previous = snapshot;
    final region = user.watchProviderRegion;
    final titles = OfflineSavedTitle.fromUser(user);
    final keys = titles.map((e) => e.key).toSet();
    final sameOwner = previous?.userId == user.id;
    final availability = <String, OfflineAvailability>{
      if (sameOwner)
        for (final e in previous!.availability.entries)
          if (keys.contains(e.key) && e.value.region == region) e.key: e.value,
    };
    final cachedOffers = _auth!.cachedWatchProviderRegion == region
        ? _auth!.cachedWatchProvidersByMovieId
        : const <int, List<WatchProvider>>{};
    for (final e in cachedOffers.entries) {
      final key = 'movie:${e.key}';
      if (!keys.contains(key)) continue;
      if (_providerSources[e.key] != e.value ||
          !availability.containsKey(key)) {
        availability[key] = OfflineAvailability(
            region: region,
            savedAt: DateTime.now(),
            offers: List.unmodifiable(e.value));
        _providerSources[e.key] = e.value;
      }
    }
    await _save(
        OfflineLibrarySnapshot(
            identity: _identity!,
            scope: scope,
            userId: user.id,
            region: region,
            savedAt: DateTime.now(),
            titles: List.unmodifiable(titles),
            diary: sameOwner ? previous!.diary : const [],
            externalCompanionNames: sameOwner ? previous!.guestNames : const {},
            diarySavedAt: sameOwner ? previous!.diarySavedAt : null,
            availability: Map.unmodifiable(availability),
            selectedProviderIds: Set.unmodifiable(_auth!
                    .cachedUserWatchProviderIds ??
                (sameOwner ? previous!.selectedProviderIds : const <int>{}))),
        generation);
  }

  Future<void> _automatic() async {
    if (!canRefresh || !_foreground || _suspended || syncing) return;
    final generation = _generation;
    final user = _auth!.dbUser;
    if (user?.hasLibrarySnapshot != true) return;
    try {
      final last = snapshot?.diarySavedAt;
      if (_diaryActivity != _auth!.activityVersion ||
          last == null ||
          DateTime.now().difference(last) > const Duration(hours: 6)) {
        await refresh(providerLimit: 20);
      } else {
        await _capture(user!, generation);
      }
    } catch (_) {
      if (_owns(generation)) {
        notice = 'Couldn’t update the saved copy. Your previous copy is kept.';
        _changed();
      }
    }
  }

  Future<void> refresh(
      {bool includeProviders = true, int? providerLimit}) async {
    if (!canRefresh || syncing || !_foreground) return;
    _suspended = false;
    final generation = _generation, auth = _auth!;
    final initialActivity = auth.activityVersion;
    syncing = true;
    notice = null;
    providersDone = 0;
    providersTotal = 0;
    _changed();
    try {
      if (!await auth.ensureLibraryLoaded() || !_owns(generation)) return;
      final user = auth.dbUser;
      if (user == null || !user.hasLibrarySnapshot) return;
      final activity = auth.activityVersion;
      bool current() =>
          _owns(generation) &&
          _foreground &&
          auth.dbUser?.id == user.id &&
          auth.activityVersion == activity;
      await _capture(user, generation);
      if (!current()) return;
      try {
        final diary =
            await service.diary(user.id).timeout(const Duration(seconds: 20));
        if (!current()) return;
        await _save(
            snapshot!.copyWith(
                diary: List.unmodifiable(
                    diary.where((e) => e.userId == user.id && !e.removed)),
                diarySavedAt: DateTime.now()),
            generation);
        _diaryActivity = activity;
      } catch (_) {
        if (current()) {
          notice =
              'The diary couldn’t refresh. The previous diary copy is kept.';
        }
      }
      if (!current()) return;
      if (includeProviders) {
        final selected = await service.selectedProviders(user.id);
        if (!current()) return;
        await _save(
            snapshot!.copyWith(
                selectedProviderIds: selected.map((e) => e.id).toSet()),
            generation);
        final titles = providerLimit == null
            ? snapshot!.titles
            : snapshot!.titles
                .where((title) {
                  final saved = snapshot!.availability[title.key];
                  return saved == null ||
                      saved.region != user.watchProviderRegion ||
                      DateTime.now().difference(saved.savedAt) >
                          const Duration(days: 1);
                })
                .take(providerLimit)
                .toList(growable: false);
        providersTotal = titles.length;
        for (var i = 0; i < titles.length; i += 4) {
          if (!current()) return;
          final batch = titles.skip(i).take(4);
          final results = await Future.wait(batch.map((title) async {
            try {
              final offers = await service
                  .providers(title, user.watchProviderRegion)
                  .timeout(const Duration(seconds: 12));
              return MapEntry(
                  title.key,
                  OfflineAvailability(
                      region: user.watchProviderRegion,
                      savedAt: DateTime.now(),
                      offers: offers));
            } catch (_) {
              return null;
            }
          }));
          if (!current()) return;
          final completed = results
              .whereType<MapEntry<String, OfflineAvailability>>()
              .toList();
          await _save(
              snapshot!.copyWith(availability: {
                ...snapshot!.availability,
                ...Map.fromEntries(completed)
              }),
              generation);
          providersDone += batch.length;
          if (completed.length != batch.length) {
            notice =
                'Some provider details couldn’t update. Existing details are kept.';
            break; // A connection failure must not trigger requests for the whole library.
          }
        }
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
        if (initialActivity != auth.activityVersion &&
            !_suspended &&
            _foreground) {
          _timer?.cancel();
          _timer = Timer(debounce, _automatic);
        }
      }
    }
  }

  Future<void> clear() async {
    final identity = _identity;
    if (identity == null) return;
    _timer?.cancel();
    _suspended = true;
    _writeRevision++;
    _generation++;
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
    if (!_foreground) _timer?.cancel();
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
