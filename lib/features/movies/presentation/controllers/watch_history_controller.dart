import 'dart:async';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import '../../data/watch_history_service.dart';
import '../../models/watch_history_item.dart';

/// One instance per account and media type. Older servers support only
/// complete arrays, so their search and ordering stay local.
class WatchHistoryController extends ChangeNotifier {
  WatchHistoryController(this.userId,
      {this.shows = false, this.service = const WatchHistoryService()});
  final String? userId;
  final bool shows;
  final WatchHistoryService service;
  int _generation = 0;
  int? _activityVersion;
  String _query = '', _sort = 'dateDesc';
  bool? _paged;
  Timer? _search;
  final _ids = <int>{};
  final _duringRefresh = <int, WatchHistoryItem>{};
  List<WatchHistoryItem> _loaded = [];
  List<WatchHistoryItem> items = [];
  int total = 0;
  String? _cursor;
  bool get hasMore => _cursor != null;
  bool refreshing = false, loadingMore = false;
  bool get loading => refreshing && items.isEmpty;
  String? error;
  bool pageFailed = false;
  bool _disposed = false;

  void activate(int version, String query, String sort) {
    final reload = version != _activityVersion;
    final search = query != _query;
    final reordered = _sort != sort;
    if (!reload && !search && !reordered) return;
    _activityVersion = version;
    _query = query;
    _sort = sort;
    _search?.cancel();
    if (!reload && _paged == false) {
      _filter();
      return;
    }
    if (search || reordered) {
      ++_generation;
      _cursor = null;
      _loaded = [];
      items = [];
      loadingMore = false;
      error = null;
      pageFailed = false;
    }
    if (!reload && search && query.isNotEmpty) {
      refreshing = true;
      notifyListeners();
      _search = Timer(const Duration(milliseconds: 250), refresh);
    } else {
      unawaited(refresh());
    }
  }

  void _filter() {
    final term = _query.toLowerCase();
    items =
        _loaded.where((row) => row.title.toLowerCase().contains(term)).toList();
    WatchHistoryItem.sort(items, _sort);
    notifyListeners();
  }

  Future<void> refresh() async {
    _search?.cancel();
    final owner = userId;
    final request = ++_generation;
    _duringRefresh.clear();
    loadingMore = false;
    pageFailed = false;
    error = null;
    if (owner == null) {
      error = 'Sign in to load your watch history.';
      notifyListeners();
      return;
    }
    refreshing = true;
    notifyListeners();
    try {
      final page =
          await service.read(owner, shows: shows, query: _query, sort: _sort);
      if (request != _generation) return;
      _paged = page.paged;
      _replace(page.items);
      _cursor = page.nextCursor;
      total = page.total;
      if (page.paged) {
        _ids
          ..clear()
          ..addAll(_loaded.map((item) => item.id));
        items = _loaded;
      } else {
        _filter();
        if (!shows && _loaded.isNotEmpty) {
          try {
            final enriched = await service.enrichLegacyFilms(owner, _loaded);
            if (request != _generation) return;
            _replace(enriched);
            _filter();
          } catch (_) {
            if (request == _generation) {
              error =
                  'Some watch details couldn’t load. Your saved history is still here.';
            }
          }
        }
      }
    } catch (_) {
      if (request != _generation) return;
      error = shows
          ? 'Couldn’t load your watched shows.'
          : 'Couldn’t load your watch history.';
    } finally {
      if (request == _generation) {
        refreshing = false;
        _duringRefresh.clear();
        notifyListeners();
      }
    }
  }

  // A save can finish while a pull-to-refresh or legacy enrichment is in flight.
  void _replace(List<WatchHistoryItem> rows) {
    _loaded = rows;
    if (_duringRefresh.isEmpty) return;
    for (var i = 0; i < rows.length; i++) {
      final change = _duringRefresh[rows[i].id];
      if (change == null) continue;
      rows[i] = rows[i].updated(
          watch: change.latest,
          count: change.latest == null ? null : change.watchCount,
          hasReview: rows[i].reviewed || change.reviewed);
    }
    if (_paged == true && _sort.startsWith('date')) {
      WatchHistoryItem.sort(rows, _sort);
    }
  }

  // A backdated edit can move one loaded film past the current cursor.
  // Keep the fast append path for already ordered pages.
  void _insert(WatchHistoryItem item) {
    int compare(WatchHistoryItem a, WatchHistoryItem b) =>
        WatchHistoryItem.compareDate(a, b, _sort);
    if (!_sort.startsWith('date') ||
        _loaded.isEmpty ||
        compare(_loaded.last, item) <= 0) {
      _loaded.add(item);
    } else {
      _loaded.insert(lowerBound(_loaded, item, compare: compare), item);
    }
  }

  Future<void> loadMore() async {
    final cursor = _cursor;
    if (cursor == null || refreshing || loadingMore || _disposed) return;
    final request = _generation;
    loadingMore = true;
    pageFailed = false;
    notifyListeners();
    try {
      final page = await service.read(userId!,
          shows: shows, query: _query, sort: _sort, cursor: cursor);
      if (request != _generation) return;
      if (!page.paged || page.nextCursor == cursor) {
        throw StateError('Invalid page');
      }
      for (final item in page.items) {
        if (_ids.add(item.id)) _insert(item);
      }
      _cursor = page.nextCursor;
      if (page.items.isNotEmpty) total = page.total;
    } catch (_) {
      if (request == _generation) pageFailed = true;
    } finally {
      if (request == _generation) {
        loadingMore = false;
        notifyListeners();
      }
    }
  }

  // Consume only the activity change emitted by this screen's own save.
  // Other screens still receive the normal auth invalidation.
  void savedActivity(int version) {
    if (_activityVersion == version - 1) _activityVersion = version;
  }

  void patch(int id, {List<MovieWatchEntry>? watches, bool reviewed = false}) {
    if (_disposed) return;
    final index = _loaded.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final item = _loaded[index];
    final watch = watches?.firstOrNull;
    final updated = item.updated(
        watch: watch,
        count: watches?.length,
        hasReview: reviewed || item.reviewed || watch?.reviewBody != null);
    if (refreshing) _duringRefresh[id] = updated;
    if (_paged == true &&
        _sort.startsWith('date') &&
        updated.date != item.date) {
      _loaded.removeAt(index);
      _insert(updated);
    } else {
      _loaded[index] = updated;
    }
    if (_paged == true) {
      notifyListeners();
    } else {
      _filter();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _search?.cancel();
    super.dispose();
  }
}
