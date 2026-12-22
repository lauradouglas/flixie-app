import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../data/pick_collection_store.dart';
import '../../models/flixie_pick.dart';
import '../../data/pick_collection_service.dart';

class PickCollectionChoice {
  PickCollectionChoice(
      {this.choice = 'skip',
      this.rating,
      String? draftId,
      this.done = false,
      this.attempted = false})
      : draftId = draftId ?? const Uuid().v4();
  String choice;
  int? rating;
  final String draftId;
  bool done, attempted;
  Map<String, dynamic> toJson() => {
        'choice': choice,
        'rating': rating,
        'draftId': draftId,
        'done': done,
        'attempted': attempted
      };
}

class PickCollectionController extends ChangeNotifier {
  PickCollectionController(this.pick,
      {this.store = PickCollectionStore.instance,
      this.service = const PickCollectionService()});
  final FlixiePick pick;
  final PickCollectionStore store;
  final PickCollectionService service;
  final _rows = <String, PickCollectionChoice>{};
  PickCollectionChoice row(FlixiePickFilm film) => _rows[film.mediaKey]!;
  late final List<FlixiePickFilm> films = _distinctFilms();

  List<FlixiePickFilm> _distinctFilms() {
    final seen = <String>{};
    return List.unmodifiable(
        pick.films.where((film) => seen.add(film.mediaKey)));
  }

  String? owner, error;
  bool ready = false, busy = false, pending = false;
  int expires =
      DateTime.now().add(const Duration(hours: 2)).millisecondsSinceEpoch;
  int get selected => _rows.values.where((r) => r.choice != 'skip').length;
  int get remaining =>
      _rows.values.where((r) => r.choice != 'skip' && !r.done).length;
  int get saved => _rows.values.where((r) => r.done).length;
  bool get complete => selected > 0 && remaining == 0;
  bool _disposed = false;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Map<String, dynamic> get data => {
        'slug': pick.slug,
        'title': pick.title,
        'owner': owner,
        'pending': pending,
        'expires': expires,
        'rows': {for (final e in _rows.entries) e.key: e.value.toJson()}
      };

  Future<void> load(String? actor) async {
    try {
      var old = await store.read();
      if (old?['owner'] != null && old!['owner'] != actor) {
        await store.clear();
        old = null;
      }
      owner = actor;
      for (final film in films) {
        final raw = old?['slug'] == pick.slug
            ? (old!['rows'] as Map)[film.mediaKey]
            : null;
        final valid = raw is Map &&
            const ['skip', 'watchlist', 'watched'].contains(raw['choice']) &&
            (!film.isShow || raw['choice'] != 'watched') &&
            (raw['rating'] == null ||
                raw['rating'] is int &&
                    raw['rating'] >= 1 &&
                    raw['rating'] <= 10) &&
            raw['draftId'] is String &&
            RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-4[0-9a-fA-F]{3}-[89aAbB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$')
                .hasMatch(raw['draftId']);
        _rows[film.mediaKey] = valid
            ? PickCollectionChoice(
                choice: raw['choice'],
                rating: raw['rating'],
                draftId: raw['draftId'],
                done: raw['done'] == true,
                attempted: raw['attempted'] == true)
            : PickCollectionChoice();
      }
      if (old?['slug'] == pick.slug) {
        expires = old!['expires'];
        pending = old['pending'] == true;
      }
      ready = true;
      error = null;
    } catch (_) {
      error = 'Couldn’t open your choices. Please try again.';
    }
    _notify();
  }

  Future<void> edit(void Function() change) async {
    if (!ready || busy) return;
    busy = true;
    error = null;
    change();
    _notify();
    try {
      await store.write(data);
    } catch (_) {
      error = 'Couldn’t keep these choices on this device. Please try again.';
    } finally {
      busy = false;
      _notify();
    }
  }

  bool locked(FlixiePickFilm film) =>
      busy || row(film).done || row(film).attempted;
  Future<void> choose(FlixiePickFilm film, String value) async {
    if (locked(film) ||
        !const ['watchlist', 'watched'].contains(value) ||
        film.isShow && value == 'watched') {
      return;
    }
    await edit(() {
      row(film).choice = row(film).choice == value ? 'skip' : value;
      if (row(film).choice != 'watched') row(film).rating = null;
    });
  }

  Future<void> rate(FlixiePickFilm film, int? rating) async {
    if (locked(film) ||
        row(film).choice != 'watched' ||
        rating != null && (rating < 1 || rating > 10)) {
      return;
    }
    await edit(() => row(film).rating = rating);
  }

  Future<void> selectAll() => edit(() {
        for (final r in _rows.values
            .where((r) => r.choice == 'skip' && !r.attempted && !r.done)) {
          r.choice = 'watchlist';
        }
      });
  Future<void> clear() => edit(() {
        for (final r in _rows.values.where((r) => !r.attempted && !r.done)) {
          r.choice = 'skip';
          r.rating = null;
        }
      });
  Future<bool> beginSignup() async {
    if (busy || selected == 0) return false;
    await edit(() => pending = true);
    return error == null;
  }

  Future<void> pause() => edit(() => pending = false);

  Future<void> save(
      {required String actor,
      required bool Function() active,
      required Set<String> watchlist,
      required Set<String> watched}) async {
    if (!ready || busy || owner != actor || !active()) return;
    busy = true;
    error = null;
    _notify();
    try {
      if (DateTime.now().millisecondsSinceEpoch >= expires) {
        ready = false;
        throw StateError('Expired');
      }
      var changed = false;
      for (final film in films) {
        final r = row(film);
        if (r.choice == 'skip' || r.done) continue;
        if (!active()) throw StateError('Account changed');
        final exists = r.choice == 'watched'
            ? watched.contains(film.mediaKey)
            : watchlist.contains(film.mediaKey);
        if (!exists) {
          r.attempted = true;
          // Freeze this draft before sending it. The same checkpoint records
          // the previous success, so no separate between-title write is needed.
          await store.write(data);
          if (!active()) throw StateError('Account changed');
          await service.save(actor, film, r.choice, r.rating, r.draftId);
          if (!active()) throw StateError('Account changed');
        }
        r.done = true;
        changed = true;
        _notify();
      }
      if (changed && active()) await store.write(data);
    } catch (_) {
      if (active()) {
        error =
            'Couldn’t save all your choices. Retry saves only the remaining titles.';
      }
    } finally {
      busy = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
