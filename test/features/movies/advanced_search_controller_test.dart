import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/models/person.dart';
import 'package:flixie_app/models/search_result.dart';
import 'package:flixie_app/features/movies/models/shared_title.dart';
import 'package:flixie_app/features/movies/presentation/controllers/advanced_search_controller.dart';
import 'support/advanced_search_fixture.dart';

Person person(int i) => Person.fromJson(AdvancedSearchFixture.people[i]);
PersonCredits credits(int id) =>
    PersonCredits.fromJson(AdvancedSearchFixture.credits(id));

void main() {
  test(
      'person search department and existing detail department both survive mapping',
      () {
    expect(person(1).department, 'Directing');
    expect(
        Person.fromJson({
          'id': 1,
          'name': 'Casey',
          'department': 'Writing',
          'known_for_department': 'Directing'
        }).department,
        'Writing');
  });
  test(
      'requires distinct people; filters all matching films/shows without reads',
      () async {
    final calls = <int>[];
    final state = AdvancedSearchController(loadCredits: (id) async {
      calls.add(id);
      return credits(id);
    });
    addTearDown(state.dispose);
    await state.search();
    expect(calls, isEmpty);
    state.selectPerson(person(0), first: true);
    expect(state.selectPerson(person(0), first: false), isFalse);
    expect(state.canSearch, isFalse);
    state.selectPerson(person(1), first: false);
    await state.search();
    expect(state.titles, hasLength(3));
    state.setFilter(SharedTitleFilter.shows);
    expect(state.visibleTitles.single.title, 'Local TV collaboration');
    state.setFilter(SharedTitleFilter.films);
    expect(state.visibleTitles.map((t) => t.title), ['The Odyssey', 'Tenet']);
    expect(calls, [990000001, 990000002]);
  });

  test('changing a person auto searches and rejects an older pending pair',
      () async {
    final old = Completer<PersonCredits>();
    final state = AdvancedSearchController(
        loadCredits: (id) async =>
            id == 990000002 ? await old.future : credits(id));
    addTearDown(state.dispose);
    state.selectPerson(person(0), first: true);
    state.selectPerson(person(1), first: false);
    final pending = state.search();
    await state.search(); // Repeated submit is ignored while pending.
    state.selectPerson(person(2), first: false);
    await Future<void>.delayed(Duration.zero);
    expect(state.titles.single.title, 'Alien');
    old.complete(credits(990000002));
    await pending;
    expect(state.titles.single.title, 'Alien');
    expect(state.failed, isFalse);
  });

  test('failure is distinct from empty and retry reads the pair again',
      () async {
    var fail = true;
    final state = AdvancedSearchController(loadCredits: (id) async {
      if (fail) throw StateError('offline');
      return credits(id);
    });
    addTearDown(state.dispose);
    state.selectPerson(person(0), first: true);
    state.selectPerson(person(1), first: false);
    await state.search();
    expect(state.failed, isTrue);
    expect(state.isLoading, isFalse);
    fail = false;
    await state.search();
    expect(state.failed, isFalse);
    expect(state.titles, hasLength(3));
  });

  test('late credits after disposal never publish', () async {
    final pending = Completer<PersonCredits>();
    final state = AdvancedSearchController(loadCredits: (_) => pending.future);
    var changes = 0;
    state.addListener(() => changes++);
    state.selectPerson(person(0), first: true);
    state.selectPerson(person(1), first: false);
    final future = state.search();
    final before = changes;
    state.dispose();
    pending.complete(credits(990000001));
    await future;
    expect(changes, before);
  });

  test('example resolves exact catalogue names without hardcoded person IDs',
      () async {
    final queries = <String>[];
    final state = AdvancedSearchController(
        searchPeople: (query, {type = 'all', page = 1}) async {
      expect(type, 'person');
      queries.add(query);
      return SearchResults.fromJson({
        'results': [
          if (query == 'Robert Pattinson')
            AdvancedSearchFixture.people[0]
          else
            AdvancedSearchFixture.people[1],
        ]
      });
    });
    addTearDown(state.dispose);
    await state.useExample();
    expect(queries, ['Robert Pattinson', 'Christopher Nolan']);
    expect(state.first?.id, 990000001);
    expect(state.second?.id, 990000002);
    expect(state.canSearch, isTrue);
    expect(state.hasSearched, isFalse);
  });

  test('manual selection supersedes an in-flight example', () async {
    final pending = Completer<SearchResults>();
    final state = AdvancedSearchController(
        searchPeople: (_, {type = 'all', page = 1}) => pending.future);
    addTearDown(state.dispose);
    final future = state.useExample();
    state.selectPerson(person(2), first: true);
    pending.complete(const SearchResults(
        page: 1, totalPages: 1, totalResults: 0, results: []));
    await future;
    expect(state.first?.id, 990000003);
    expect(state.exampleFailed, isFalse);
    expect(state.exampleLoading, isFalse);
  });
}
