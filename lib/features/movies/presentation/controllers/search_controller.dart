import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/models/person.dart';
import '../../data/person_service.dart';
import '../../models/search_history_entry.dart';
import '../search_credit_selection.dart';
import 'package:flixie_app/models/search_result.dart';
import '../../data/search_service.dart';
import '../../data/search_history_store.dart';
import '../widgets/search/search_mode.dart';

typedef SearchMedia = Future<SearchResults> Function(String query,
    {String type, int page});
typedef SearchEntities = Future<SearchEntityResults> Function(String query,
    {int page});

/// Query, debounce and request ownership for one mounted Search screen.
class SearchScreenController extends ChangeNotifier {
  SearchScreenController({
    SearchMedia? search,
    Future<PersonCredits> Function(int)? loadCredits,
    this.onSearchCompleted,
    SearchEntities? collections,
    SearchEntities? companies,
    SearchHistoryStore? history,
  })  : _loadCredits = loadCredits ?? PersonService.getPersonCredits,
        _search = search ?? SearchService.search,
        _collections = collections ?? SearchService.searchCollection,
        _companies = companies ?? SearchService.searchCompany,
        _history = history ?? SearchHistoryStore() {
    _historyReady = _loadHistory();
  }
  factory SearchScreenController.studio(SearchEntityResult studio) {
    final controller = SearchScreenController(
        search: (_, {type = 'movie', page = 1}) =>
            SearchService.studioFilms(studio.id, page: page));
    controller._mode = SearchMode.movies;
    controller._query = studio.name;
    unawaited(controller._perform());
    return controller;
  }

  final void Function(SearchMode mode, int resultCount)? onSearchCompleted;
  final Future<PersonCredits> Function(int) _loadCredits;
  final SearchMedia _search;
  SearchResultItem? _featured;
  SearchResultItem? get featured => _featured;
  SearchCredits? _credits;
  SearchCredits? get credits => _credits;
  int _creditGeneration = 0;
  String? _submitted;
  SearchHistoryEntry? detailsFor(String term) => _history.details[term];
  final SearchEntities _collections, _companies;
  final SearchHistoryStore _history;
  late final Future<void> _historyReady;
  Timer? _debounce;
  bool _disposed = false;
  int _generation = 0;
  Future<void>? _pending;
  String? _pendingKey;
  bool _failedLoadMore = false, _failedRefresh = false;

  String _query = '';
  SearchMode _mode = SearchMode.all;
  List<String> _recentSearches = const [];
  SearchResults? _results;
  SearchEntityResults? _entityResults;
  bool _isSearching = false, _loadingMore = false, _searchFailed = false;
  String get query => _query;
  SearchMode get mode => _mode;
  List<String> get recentSearches => _recentSearches;
  SearchResults? get results => _results;
  SearchEntityResults? get entityResults => _entityResults;
  bool get isSearching => _isSearching;
  bool get loadingMore => _loadingMore;
  bool get searchFailed => _searchFailed;
  int get _page => _results?.page ?? _entityResults?.page ?? 0;
  bool get hasMore =>
      _page < (_results?.totalPages ?? _entityResults?.totalPages ?? 0);
  bool get failedRefresh => _failedRefresh;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _loadHistory() async {
    try {
      final recent = await _history.read();
      if (!_disposed) {
        _recentSearches = List.unmodifiable(recent);
        _notify();
      }
    } catch (_) {
      /* History storage failure must not prevent catalogue search. */
    }
  }

  Future<void> saveHistory(String value,
      {SearchResultItem? item, SearchEntityResult? entity}) async {
    if (_disposed || value.trim().isEmpty) return;
    final mode = _mode.name;
    await _historyReady;
    if (_disposed) return;
    final term = value.trim();
    final previous = _recentSearches
        .where((q) => q.toLowerCase() == term.toLowerCase())
        .firstOrNull;
    final prior = _history.details[previous];
    final detail = item != null
        ? SearchHistoryEntry.media(mode, item)
        : entity != null
            ? SearchHistoryEntry.entity(mode, entity)
            : prior?.mode == mode
                ? prior!
                : SearchHistoryEntry(mode);
    _history.details[term] = detail;
    await _replaceHistory([term, ..._recentSearches.where((q) => q != previous)]
        .take(SearchHistoryStore.limit));
  }

  Future<void> _replaceHistory(Iterable<String> values) async {
    _recentSearches = List.unmodifiable(values);
    _history.details.removeWhere((term, _) => !_recentSearches.contains(term));
    _notify();
    try {
      await _history.write(_recentSearches);
    } catch (_) {
      // Keep this session usable if the device cannot save history.
    }
  }

  Future<void> removeHistory([String? value]) async {
    await _historyReady;
    if (_disposed) return;
    await _replaceHistory(
        _recentSearches.where((q) => value != null && q != value));
  }

  VoidCallback removeWithUndo([String? value]) {
    final previous = _recentSearches;
    final details = Map.of(_history.details);
    unawaited(removeHistory(value));
    return () {
      if (_disposed) return;
      final added =
          _recentSearches.where((q) => !previous.contains(q)).toList();
      for (final term in previous) {
        if (details[term] case final entry?) {
          _history.details.putIfAbsent(term, () => entry);
        }
      }
      unawaited(_replaceHistory(
          [...added, ...previous].take(SearchHistoryStore.limit)));
    };
  }

  void changeQuery(String value) {
    if (_disposed) return;
    _resetRequest();
    _query = value;
    _isSearching = value.trim().isNotEmpty;
    _notify();
    if (_isSearching) {
      _debounce = Timer(
        const Duration(milliseconds: 400),
        () => unawaited(_perform()),
      );
    }
  }

  Future<void> submit(String value) {
    if (_disposed || value.trim().isEmpty) return Future.value();
    _debounce?.cancel();
    if (_query != value) _resetRequest();
    _query = value;
    _submitted = value.trim();
    unawaited(saveHistory(value));
    return _perform();
  }

  Future<void> setMode(SearchMode value) {
    if (_disposed || value == _mode) return Future.value();
    _resetRequest();
    _mode = value;
    _isSearching = _query.trim().isNotEmpty;
    _notify();
    return _isSearching ? _perform() : Future.value();
  }

  void _resetRequest() {
    _debounce?.cancel();
    _generation++;
    _pending = null;
    _pendingKey = null;
    _featured = null;
    _credits = null;
    _submitted = null;
    _creditGeneration++;
    _results = null;
    _entityResults = null;
    _loadingMore = false;
    _isSearching = false;
    _searchFailed = false;
    _failedRefresh = false;
  }

  Future<void> refresh() {
    if (_disposed) return Future.value();
    _debounce?.cancel();
    return _query.trim().isEmpty ? _loadHistory() : _perform(refresh: true);
  }

  Future<void> loadMore() {
    if (_disposed || _isSearching || !hasMore) return Future.value();
    if (_pending != null) return _pending!;
    return _perform(loadMore: true);
  }

  Future<void> retry() =>
      _perform(loadMore: _failedLoadMore, refresh: _failedRefresh);

  Future<void> _perform({bool loadMore = false, bool refresh = false}) {
    if (_disposed || _query.trim().isEmpty) return Future.value();
    final page = loadMore ? _page + 1 : 1;
    final key = '${_mode.name}/${_query.trim()}/$page/$loadMore/$refresh';
    if (_pendingKey == key && _pending != null) return _pending!;
    final generation = ++_generation;
    final selectedMode = _mode;
    final term = _query.trim();
    _isSearching = !loadMore && !refresh;
    _loadingMore = loadMore;
    _searchFailed = false;
    _failedLoadMore = loadMore;
    _failedRefresh = refresh;
    _pendingKey = key;
    _notify();
    return _pending = _read(term, selectedMode, page, generation, loadMore);
  }

  Future<void> _read(
    String term,
    SearchMode selectedMode,
    int page,
    int generation,
    bool loadMore,
  ) async {
    bool current() => !_disposed && generation == _generation;
    try {
      final SearchResults? media;
      final SearchEntityResults? entities;
      if (selectedMode == SearchMode.collections ||
          selectedMode == SearchMode.companies) {
        media = null;
        entities = await Future.sync(
          () => (selectedMode == SearchMode.collections
              ? _collections
              : _companies)(term, page: page),
        );
      } else {
        entities = null;
        media = await Future.sync(
          () => _search(
            term,
            type: switch (selectedMode) {
              SearchMode.movies => 'movie',
              SearchMode.shows => 'tv',
              SearchMode.people => 'person',
              _ => 'all',
            },
            page: page,
          ),
        );
      }
      if (!current()) return;
      _results = loadMore && media != null
          ? SearchResults(
              page: media.page,
              results: [...?_results?.results, ...media.results],
              totalPages: media.totalPages,
              totalResults: media.totalResults,
            )
          : media;
      _entityResults = loadMore && entities != null
          ? SearchEntityResults(
              page: entities.page,
              results: [...?_entityResults?.results, ...entities.results],
              totalPages: entities.totalPages,
              totalResults: entities.totalResults)
          : entities;
      if (page == 1) {
        final rows = media?.results ?? const <SearchResultItem>[];
        _featured =
            selectedMode == SearchMode.all ? featuredPerson(term, rows) : null;
        _credits = null;
        final ticket = ++_creditGeneration;
        if (_featured case final match?) {
          unawaited(_getCredits(match, ticket));
        }
        if (_submitted == term) {
          _submitted = null;
          final key = term.toLowerCase();
          final match = _featured ??
              rows
                  .where((r) =>
                      (r.movie?.name ?? r.show?.name ?? r.person?.name)
                          ?.toLowerCase() ==
                      key)
                  .firstOrNull;
          final entity = entities?.results
              .where((e) => e.name.toLowerCase() == key)
              .firstOrNull;
          if (match != null || entity != null) {
            unawaited(saveHistory(term, item: match, entity: entity));
          }
        }
        onSearchCompleted?.call(
            selectedMode, media?.totalResults ?? entities?.totalResults ?? 0);
      }
    } catch (_) {
      if (current()) _searchFailed = true;
    } finally {
      if (current()) {
        _pending = null;
        _pendingKey = null;
        _isSearching = false;
        _loadingMore = false;
        _notify();
      }
    }
  }

  Future<void> _getCredits(SearchResultItem match, int ticket) async {
    try {
      final credits = await _loadCredits(match.person!.id);
      if (_disposed || ticket != _creditGeneration) return;
      _credits = selectSearchCredits(match, credits, _results!.results);
      _notify();
    } catch (_) {
      // Optional credits must never block direct matches or their pagination.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    _generation++;
    _pending = null;
    _results = null;
    _entityResults = null;
    _recentSearches = const [];
    super.dispose();
  }
}
