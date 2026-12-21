import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/models/person.dart';
import 'package:flixie_app/features/movies/presentation/shared_title_selection.dart';
import 'support/advanced_search_fixture.dart';

void main() {
  test('matches full cast and crew by media type and ID, merging repeated jobs',
      () {
    final matches = selectSharedTitles(
      PersonCredits.fromJson(AdvancedSearchFixture.credits(990000001)),
      PersonCredits.fromJson(AdvancedSearchFixture.credits(990000002)),
    );
    expect(matches.map((t) => t.title),
        ['The Odyssey', 'Tenet', 'Local TV collaboration']);
    expect(matches.map((t) => (t.isShow, t.id)),
        [(false, 2), (false, 1), (true, 1)]);
    expect(matches[1].firstRoles, ['Cast']);
    expect(matches[1].secondRoles, ['Director', 'Writer']);
    expect(matches.last.secondRoles, ['Producer']);
    expect(matches.any((t) => t.id == 42 || t.id == 900), isFalse);
  });

  test('cast/cast and crew/crew work in either person order', () {
    final a = PersonCredits.fromJson(AdvancedSearchFixture.credits(990000001));
    final b = PersonCredits.fromJson(AdvancedSearchFixture.credits(990000003));
    expect(selectSharedTitles(a, b).single.title, 'Alien');
    final crew =
        PersonCredits.fromJson(AdvancedSearchFixture.credits(990000002));
    expect(selectSharedTitles(crew, crew), hasLength(4));
    final swapped = selectSharedTitles(crew, a);
    expect(swapped[1].firstRoles, ['Director', 'Writer']);
    expect(swapped[1].secondRoles, ['Cast']);
  });

  test('empty full credits do not manufacture a known-for match', () {
    final empty = PersonCredits.fromJson(AdvancedSearchFixture.credits(0));
    expect(selectSharedTitles(empty, empty), isEmpty);
  });
}
