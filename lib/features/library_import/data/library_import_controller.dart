import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'library_import_models.dart';
import 'library_import_service.dart';
import 'library_import_store.dart';

export 'library_import_service.dart' show ImportRequest;

class LibraryImportController extends ChangeNotifier {
  LibraryImportController(
      {required this.userId,
      required this.isCurrentUser,
      ImportRequest? request,
      LibraryImportStore? store})
      : _service = LibraryImportService(userId, request: request),
        _store = store ?? LibraryImportStore(userId);

  final String userId;
  final bool Function() isCurrentUser;
  final LibraryImportService _service;
  final LibraryImportStore _store;
  LibraryImportData? _data;
  LibraryImportData? get data => _data;
  set data(LibraryImportData? value) {
    _data = value;
    _countRows();
  }

  bool busy = false;
  bool paused = false;
  bool _disposed = false;
  String? error;
  String phase = '';
  bool _includeRatings = true;
  bool _includeWatchlist = true;
  bool get includeRatings => _includeRatings;
  bool get includeWatchlist => _includeWatchlist;
  set includeRatings(bool value) {
    _includeRatings = value;
    _countRows();
  }

  set includeWatchlist(bool value) {
    _includeWatchlist = value;
    _countRows();
  }

  int _readyCount = 0;
  int get readyCount => _readyCount;
  int _doneCount = 0;
  int get doneCount => _doneCount;
  int _pendingCount = 0;
  int get pendingCount => _pendingCount;
  int _ratingCount = 0;
  int get ratingCount => _ratingCount;
  int _watchlistCount = 0;
  int get watchlistCount => _watchlistCount;

  bool _ready(LibraryImportRow row) =>
      row.status == 'ready' &&
      ((includeRatings && row.rating != null) ||
          (includeWatchlist && row.watchlist));

  // During matching/import, update progress from acknowledgements instead of
  // rescanning the entire export on every progress notification.
  void _countRows() {
    _readyCount =
        _doneCount = _pendingCount = _ratingCount = _watchlistCount = 0;
    for (final row in data?.rows ?? const <LibraryImportRow>[]) {
      if (row.rating != null) _ratingCount++;
      if (row.watchlist) _watchlistCount++;
      if (row.status == 'pending') _pendingCount++;
      if (row.status == 'done') _doneCount++;
      if (_ready(row)) _readyCount++;
    }
  }

  ImportPreview get _preview => (
        data: data!,
        includeRatings: includeRatings,
        includeWatchlist: includeWatchlist,
      );

  Future<void> restore() async {
    try {
      final preview = await _store.read();
      if (_disposed || !isCurrentUser() || data != null) return;
      if (preview != null) {
        _includeRatings = preview.includeRatings;
        _includeWatchlist = preview.includeWatchlist;
        data = preview.data;
      }
    } catch (_) {
      error =
          'The saved preview could not be opened. Choose your export again. Any items already imported are safe.';
    }
    _notify();
  }

  Future<void> setData(LibraryImportData value) async {
    if (busy || _disposed || !isCurrentUser()) return;
    await _store
        .replace((data: value, includeRatings: true, includeWatchlist: true));
    if (_disposed || !isCurrentUser()) return;
    _includeRatings = _includeWatchlist = true;
    data = value;
    error = null;
    _notify();
  }

  Future<void> clear() async {
    if (busy || _disposed || !isCurrentUser()) return;
    try {
      await _store.clear();
      data = null;
      error = null;
    } catch (_) {
      error = 'Could not clear this preview. Please try again.';
    }
    _notify();
  }

  void pause() {
    paused = true;
    _notify();
  }

  bool get _stop => paused || _disposed || !isCurrentUser();

  Map<String, dynamic> _commitBody(LibraryImportRow row) => {
        'id': row.match!['id'],
        'mediaType': row.match!['mediaType'],
        if (includeRatings && row.rating != null) 'rating': row.rating,
        if (includeRatings && row.rating != null && row.ratingDate != null)
          'ratingDate': row.ratingDate,
        'watchlist': includeWatchlist && row.watchlist,
      };

  Future<void> resolve() => _run(matching: true);
  Future<void> commit() => _run(matching: false);

  Iterable<List<int>> _batches(bool matching) sync* {
    final rows = data!.rows;
    var batch = <int>[];
    for (var i = 0; i < rows.length && !_stop; i++) {
      if (matching ? rows[i].status == 'pending' : _ready(rows[i])) {
        batch.add(i);
        if (batch.length == LibraryImportService.batchSize) {
          yield batch;
          batch = [];
        }
      }
    }
    if (batch.isNotEmpty && !_stop) yield batch;
  }

  bool _acceptMatch(LibraryImportRow row, Map<String, dynamic> result) {
    final match = result['match'];
    final candidates = result['candidates'];
    if (!result.containsKey('match') ||
        candidates is! List ||
        candidates.any((item) => item is! Map<String, dynamic>)) {
      return false;
    }
    if (match != null &&
        (match is! Map<String, dynamic> ||
            match['id'] is! int ||
            match['mediaType'] != row.mediaType)) {
      return false;
    }
    row.match = match;
    row.candidates = List<Map<String, dynamic>>.from(candidates);
    row.status = match == null ? 'review' : 'ready';
    _pendingCount--;
    if (_ready(row)) _readyCount++;
    return true;
  }

  bool _acceptCommit(LibraryImportRow row, Map<String, dynamic> result) {
    const outcomes = {'added', 'kept'};
    if ((includeRatings &&
            row.rating != null &&
            !outcomes.contains(result['rating'])) ||
        (includeWatchlist &&
            row.watchlist &&
            !outcomes.contains(result['watchlist']))) {
      return false;
    }
    row.result = result;
    row.status = 'done';
    _readyCount--;
    _doneCount++;
    return true;
  }

  Future<bool> _checkpoint(List<int> changed) async {
    try {
      await _store.checkpoint(_preview, changed);
      return true;
    } catch (_) {
      // Leave work retryable in this session too. Server commits are idempotent.
      for (final index in changed) {
        final row = data!.rows[index];
        if (row.status == 'done') {
          row.status = 'ready';
          row.result = null;
        } else {
          row.status = 'pending';
          row.match = null;
          row.candidates = [];
        }
      }
      _countRows();
      error =
          'Could not save import progress on this device. Check available storage and retry. Titles already imported are safe.';
      return false;
    }
  }

  Future<void> _run({required bool matching}) async {
    if (busy ||
        data == null ||
        _disposed ||
        !isCurrentUser() ||
        (matching ? pendingCount : readyCount) == 0) {
      return;
    }
    busy = true;
    paused = false;
    error = null;
    phase = matching ? 'Finding your titles' : 'Bringing your library over';
    _notify();
    try {
      // Persist the chosen categories before the first write can reach the API.
      if (!matching && !await _checkpoint(const [])) return;
      final rows = data!.rows;
      final accept = matching ? _acceptMatch : _acceptCommit;
      for (final batch in _batches(matching)) {
        final results = await _service.process(
          matching ? 'resolve' : 'commit',
          [
            for (final i in batch)
              matching ? rows[i].lookup() : _commitBody(rows[i])
          ],
          stopped: () => _stop,
        );
        final changed = <int>[];
        for (var j = 0; j < results.length; j++) {
          final result = results[j];
          final i = batch[j];
          if (result != null && accept(rows[i], result)) changed.add(i);
        }
        if (changed.isNotEmpty && !await _checkpoint(changed)) return;
        if (changed.length != results.length) {
          error = matching
              ? 'Some titles could not be matched. Tap Find remaining titles to retry.'
              : 'Some titles could not be saved. Tap Import remaining titles to retry.';
          break;
        }
        _notify();
      }
    } catch (exception) {
      if (matching) {
        error = exception is ApiException && exception.statusCode == 404
            ? 'Library matching is temporarily unavailable. Tap Find remaining titles to try again.'
            : exception is ApiException && exception.statusCode >= 500
                ? 'Flixie could not match titles right now. Tap Find remaining titles to try again.'
                : 'Matching paused. Check your connection and tap Find remaining titles to continue.';
      } else {
        error = exception is ApiException && exception.statusCode >= 500
            ? 'Import paused because Flixie is temporarily unavailable. Your saved items are safe. Tap Import remaining titles to retry.'
            : 'Import paused. Your saved items are safe. Check your connection and tap Import remaining titles to retry.';
      }
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<List<Map<String, dynamic>>> search(
      String title, String mediaType) async {
    if (!isCurrentUser()) throw StateError('Sign in to continue.');
    final result = await _service
        .single('resolve', {'title': title, 'mediaType': mediaType});
    return (result['candidates'] as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> select(
      LibraryImportRow row, Map<String, dynamic>? candidate) async {
    if (busy || _disposed || !isCurrentUser() || row.status == 'done') return;
    final index = data!.rows.indexOf(row);
    if (index < 0) return;
    final previous = (row.match, row.status);
    row.match = candidate;
    row.status = candidate == null ? 'skipped' : 'ready';
    try {
      await _store.checkpoint(_preview, [index]);
    } catch (_) {
      row.match = previous.$1;
      row.status = previous.$2;
      rethrow;
    }
    _countRows();
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    paused = true;
    super.dispose();
  }
}
