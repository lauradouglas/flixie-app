import '../../../../models/movie_watch_entry.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/api/api_client.dart';
import '../../data/taste_swipe_service.dart';
import '../../models/discovery_film.dart';

class DiscoveryAnswer {
  DiscoveryAnswer(this.film, this.reaction, this.revision, this.position);
  final DiscoveryFilm film;
  final DiscoveryReaction reaction;
  final String? revision;
  final int position;
}

class _PendingReaction {
  _PendingReaction(this.film, this.reaction, this.expectedRevision,
      {this.undo = false});
  final DiscoveryFilm film;
  final DiscoveryReaction reaction;
  final String? expectedRevision;
  final bool undo;
  final String operationId = const Uuid().v4();
}

class TasteSwipeController extends ChangeNotifier {
  TasteSwipeController(
      {required this.userId,
      required this.isCurrent,
      this.service = const TasteSwipeService()});
  final String userId;
  final bool Function() isCurrent;
  final TasteSwipeService service;
  List<DiscoveryFilm> films = [];
  final List<DiscoveryAnswer> answers = [];
  final Map<int, String?> _revisions = {};
  final Map<int, String> _watchDrafts = {};
  final Map<int, MovieWatchEntry> _watches = {};
  int _cursor = 0;
  int get watchedCount => _watches.length;
  DiscoveryFilm? get nextFilm {
    for (var i = index + 1; i < films.length; i++) {
      if (!_watches.containsKey(films[i].movieId)) return films[i];
    }
    return null;
  }

  void _advance() {
    do {
      _cursor++;
    } while (
        _cursor < films.length && _watches.containsKey(films[_cursor].movieId));
    finished = _cursor == films.length;
  }

  bool loading = true,
      busy = false,
      finished = false,
      dirty = false,
      _disposed = false;
  String? error;
  _PendingReaction? _pending;
  bool get current => !_disposed && isCurrent();
  bool get canChoose =>
      current && !loading && !busy && _pending == null && index < films.length;
  bool get canUndo =>
      current && !busy && !loading && _pending == null && answers.isNotEmpty;
  bool get needsRetry => _pending != null;
  int get index => _cursor;
  int get decisions =>
      answers.where((a) => a.reaction != DiscoveryReaction.skip).length;
  List<DiscoveryFilm> get interested => answers
      .where((a) => a.reaction == DiscoveryReaction.interested)
      .map((a) => a.film)
      .toList();
  void _changed() {
    if (current) notifyListeners();
  }

  Future<void> load() async {
    if (!current || busy) return;
    loading = true;
    error = null;
    _changed();
    try {
      final rows = await service.pool(userId);
      if (!current) return;
      films = rows;
      answers.clear();
      _cursor = 0;
      _watches.clear();
      _watchDrafts.clear();
      _revisions.clear();
      _pending = null;
      for (final f in rows) {
        _revisions[f.movieId] = f.revision;
      }
      finished = false;
    } catch (_) {
      if (current) error = 'Couldn’t load films. Try again.';
    } finally {
      if (current) {
        loading = false;
        _changed();
      }
    }
  }

  Future<void> choose(DiscoveryReaction reaction) async {
    if (!canChoose) return;
    final film = films[index];
    if (reaction == DiscoveryReaction.skip) {
      answers.add(
          DiscoveryAnswer(film, reaction, _revisions[film.movieId], index));
      _advance();
      error = null;
      _changed();
      return;
    }
    _pending = _PendingReaction(film, reaction, _revisions[film.movieId]);
    await retry();
  }

  Future<void> undo() async {
    if (!canUndo) return;
    final last = answers.last;
    if (last.reaction == DiscoveryReaction.skip) {
      _cursor = answers.removeLast().position;
      finished = false;
      error = null;
      _changed();
      return;
    }
    _pending =
        _PendingReaction(last.film, last.reaction, last.revision, undo: true);
    await retry();
  }

  Future<void> retry() async {
    final action = _pending;
    if (!current || busy || action == null) return;
    busy = true;
    error = null;
    // A timed-out write may have reached the server. Refresh only recommendations on exit.
    dirty = true;
    _changed();
    try {
      final receipt = await service.react(
          userId, action.film.movieId, action.reaction,
          operationId: action.operationId,
          expectedRevision: action.expectedRevision,
          undo: action.undo);
      if (!current) return;
      _revisions[action.film.movieId] = receipt.revision;
      if (action.undo) {
        _cursor = answers.removeLast().position;
        finished = false;
      } else {
        answers.add(DiscoveryAnswer(
            action.film, action.reaction, receipt.revision, index));
        _advance();
      }
      _pending = null;
    } catch (e) {
      if (!current) return;
      error = e is ApiException && (e.statusCode == 409 || e.statusCode == 404)
          ? 'This film or preference changed. Reload your films to continue.'
          : 'Couldn’t confirm your reaction. Retry to check it was saved.';
    } finally {
      busy = false;
      _changed();
    }
  }

  Future<MovieWatchEntry?> logWatch(
    int movieId, {
    required String? watchedAt,
    required double? rating,
    required bool? recommended,
    required String? notes,
    required bool watchedAtCinema,
  }) async {
    if (!canChoose || films[index].movieId != movieId) {
      throw StateError('Reopen the watch log for this film.');
    }
    busy = true;
    _changed();
    try {
      final entry = await service.logWatch(
          userId,
          LogMovieWatchRequest(
            movieId: movieId,
            draftId: _watchDrafts.putIfAbsent(movieId, () => const Uuid().v4()),
            watchedAt: watchedAt,
            rating: rating,
            recommended: recommended,
            notes: notes,
            watchedAtCinema: watchedAtCinema,
          ));
      if (!current) return null;
      if (entry.userId != userId || entry.movieId != movieId || entry.removed) {
        throw const FormatException('Couldn’t confirm your watch. Try again.');
      }
      _watches[movieId] = entry;
      _advance();
      return entry;
    } finally {
      busy = false;
      _changed();
    }
  }

  void finish() {
    if (current && !busy) {
      finished = true;
      _changed();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
