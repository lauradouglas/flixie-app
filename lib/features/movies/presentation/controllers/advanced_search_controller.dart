import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/models/person.dart';
import '../../data/person_service.dart';
import '../../data/search_service.dart';
import '../../models/shared_title.dart';
import '../shared_title_selection.dart';
import 'search_controller.dart' show SearchMedia;

class AdvancedSearchController extends ChangeNotifier {
  AdvancedSearchController({
    Future<PersonCredits> Function(int)? loadCredits,
    SearchMedia? searchPeople,
  })  : _loadCredits = loadCredits ?? PersonService.getPersonCredits,
        _searchPeople = searchPeople ?? SearchService.search;

  final Future<PersonCredits> Function(int) _loadCredits;
  final SearchMedia _searchPeople;
  Person? _first, _second;
  Person? get first => _first;
  Person? get second => _second;
  bool get canSearch => _first != null && _second != null;
  bool isLoading = false, hasSearched = false, failed = false;
  bool exampleLoading = false, exampleFailed = false;
  SharedTitleFilter _filter = SharedTitleFilter.all;
  SharedTitleFilter get filter => _filter;
  List<SharedTitle> _titles = const [];
  List<SharedTitle> get titles => _titles;
  List<SharedTitle> get visibleTitles => switch (_filter) {
        SharedTitleFilter.all => _titles,
        SharedTitleFilter.films =>
          _titles.where((t) => !t.isShow).toList(growable: false),
        SharedTitleFilter.shows =>
          _titles.where((t) => t.isShow).toList(growable: false),
      };
  int _generation = 0;
  bool _disposed = false;

  void setFilter(SharedTitleFilter filter) {
    if (_disposed || filter == _filter) return;
    _filter = filter;
    notifyListeners();
  }

  bool selectPerson(Person person, {required bool first}) {
    if (_disposed || person.id <= 0) return false;
    if (person.id == (first ? _second : _first)?.id) return false;
    if (person.id == (first ? _first : _second)?.id) return true;
    final rerun = hasSearched;
    _generation++;
    if (first) {
      _first = person;
    } else {
      _second = person;
    }
    isLoading = failed = exampleLoading = exampleFailed = false;
    _titles = const [];
    _filter = SharedTitleFilter.all;
    notifyListeners();
    if (rerun && canSearch) unawaited(search());
    return true;
  }

  Future<void> search() async {
    if (_disposed || !canSearch || isLoading) return;
    final generation = ++_generation;
    final first = _first!, second = _second!;
    isLoading = hasSearched = true;
    failed = exampleLoading = exampleFailed = false;
    _titles = const [];
    notifyListeners();
    bool current() => !_disposed && generation == _generation;
    try {
      final credits = await Future.wait([
        Future.sync(() => _loadCredits(first.id)),
        Future.sync(() => _loadCredits(second.id)),
      ], eagerError: true);
      if (current()) _titles = selectSharedTitles(credits[0], credits[1]);
    } catch (_) {
      if (current()) failed = true;
    } finally {
      if (current()) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Resolve the real catalogue identities instead of hardcoding sample IDs.
  Future<void> useExample() async {
    if (_disposed || exampleLoading || isLoading) return;
    final generation = ++_generation;
    exampleLoading = true;
    exampleFailed = false;
    notifyListeners();
    bool current() => !_disposed && generation == _generation;
    try {
      const names = ['Robert Pattinson', 'Christopher Nolan'];
      final responses = await Future.wait([
        for (final name in names)
          Future.sync(() => _searchPeople(name, type: 'person', page: 1)),
      ], eagerError: true);
      final pair = <Person>[];
      for (var i = 0; i < names.length; i++) {
        pair.add(responses[i]
            .results
            .map((item) => item.person)
            .whereType<Person>()
            .firstWhere((p) =>
                p.id > 0 && p.name.toLowerCase() == names[i].toLowerCase()));
      }
      if (pair[0].id == pair[1].id) throw StateError('Two people required');
      if (!current()) return;
      _first = pair[0];
      _second = pair[1];
      _titles = const [];
      _filter = SharedTitleFilter.all;
      failed = false;
    } catch (_) {
      if (current()) exampleFailed = true;
    } finally {
      if (current()) {
        exampleLoading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
