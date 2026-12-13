import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/offline_library/models/offline_library_snapshot.dart';
import 'package:flixie_app/features/offline_library/presentation/offline_library_selection.dart';
import 'support/offline_library_fixture.dart';
import 'support/offline_library_view_fixture.dart';

void main() {
  test('capture and JSON restore preserve film/show genres independently', () {
    final titles = OfflineSavedTitle.fromUser(offlineCasey());
    expect(titles.firstWhere((t) => t.key == 'movie:348').genres,
        ['Horror', 'Science Fiction']);
    expect(titles.firstWhere((t) => t.key == 'show:348').genres, ['Drama']);
    for (final title in titles) {
      expect(OfflineSavedTitle.fromJson(title.toJson()).genres, title.genres);
    }
  });

  test('older saved titles remain readable; missing genres are not invented',
      () {
    final title = OfflineSavedTitle.fromJson({
      'id': 348,
      'title': 'Alien',
      'isShow': false,
    });
    expect(title.genres, isEmpty);
    final parsed = OfflineSavedTitle.fromJson({
      ...title.toJson(),
      'genres': [
        ' Horror ',
        'horror',
        {'name': 'Science Fiction'},
        {},
        7,
        null,
        ''
      ],
    });
    expect(parsed.genres, ['Horror', 'Science Fiction']);
  });

  test('genre choices deduplicate case and exclude TV formats', () {
    final raw = offlineViewSnapshot().toJson();
    raw['titles'] = [
      {
        'id': 1,
        'title': 'Alien',
        'isShow': false,
        'genres': ['horror', 'TV Movie']
      },
      {
        'id': 2,
        'title': 'Alien: Earth',
        'isShow': true,
        'genres': ['Horror', 'Drama']
      },
    ];
    expect(offlineGenres(OfflineLibrarySnapshot.fromJson(raw)),
        ['Drama', 'horror']);
  });

  test('genre, media type, search and sort compose over restored saved data',
      () {
    final saved =
        OfflineLibrarySnapshot.fromJson(offlineViewSnapshot().toJson());
    expect(
        selectOfflineTitles(saved,
                genre: ' action ', sort: OfflineTitleSort.year)
            .map((t) => t.key),
        ['movie:129', 'movie:634649']);
    expect(
        selectOfflineTitles(saved,
                genre: 'Drama', filter: OfflineTitleFilter.shows)
            .map((t) => t.key),
        ['show:348']);
    expect(
        selectOfflineTitles(saved,
            genre: 'Horror', filter: OfflineTitleFilter.shows),
        isEmpty);
    expect(
        selectOfflineTitles(saved,
                genre: 'Action',
                query: ' SPIDER ',
                filter: OfflineTitleFilter.films)
            .map((t) => t.key),
        ['movie:634649']);
  });

  testWidgets(
      'genre and Films/Shows filter locally; clearing restores all titles',
      (t) async {
    final controller =
        await pumpOfflineLibraryView(t, size: const Size(390, 1200));
    await touchOffline(t, find.byKey(const ValueKey('offline-genre-filter')));
    await t.tap(find.text('Horror'));
    await t.pumpAndSettle();
    expect(
        find.byKey(const ValueKey('offline-title-movie:348')), findsOneWidget);
    expect(find.byKey(const ValueKey('offline-title-show:348')), findsNothing);
    expect(find.text('The Odyssey'), findsNothing);
    await t.tap(find.widgetWithText(FlixiePill, 'Shows'));
    await t.pumpAndSettle();
    expect(find.text('No saved titles here'), findsOneWidget);
    await touchOffline(t, find.text('Show all saved titles'));
    expect(find.text('Genre'), findsOneWidget);
    expect(find.text('The Odyssey'), findsOneWidget);
    await t.tap(find.widgetWithText(FlixiePill, 'Shows'));
    await t.pumpAndSettle();
    await touchOffline(t, find.byKey(const ValueKey('offline-genre-filter')));
    await t.tap(find.text('Drama'));
    await t.pumpAndSettle();
    expect(
        find.byKey(const ValueKey('offline-title-show:348')), findsOneWidget);
    expect(find.byKey(const ValueKey('offline-title-movie:348')), findsNothing);
    await t.enterText(find.byType(TextField), 'Odyssey');
    await t.pumpAndSettle();
    expect(find.text('No saved titles found'), findsOneWidget);
    await t.tap(find.byTooltip('Clear search'));
    await t.pumpAndSettle();
    expect(find.text('Alien: Earth'), findsOneWidget);
    final service = controller.service as OfflineFixtureService;
    expect(service.diaryReads, 0);
    expect(service.providerReads, isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('cancelling genre choice preserves the selected filter',
      (t) async {
    await pumpOfflineLibraryView(t);
    await touchOffline(t, find.byKey(const ValueKey('offline-genre-filter')));
    await t.tap(find.text('Horror'));
    await t.pumpAndSettle();
    await touchOffline(t, find.byKey(const ValueKey('offline-genre-filter')));
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    expect(find.widgetWithText(TextButton, 'Horror'), findsOneWidget);
    expect(find.text('The Odyssey'), findsNothing);
  });

  testWidgets(
      'old disk copy explains missing genres and keeps type filters usable',
      (t) async {
    final raw = offlineViewSnapshot().toJson();
    for (final title in raw['titles'] as List) {
      (title as Map).remove('genres');
    }
    await pumpOfflineLibraryView(t,
        snapshot: OfflineLibrarySnapshot.fromJson(raw));
    await touchOffline(t, find.byKey(const ValueKey('offline-genre-filter')));
    expect(
        find.text(
            'Genre details aren’t saved yet. Update your saved copy when connected.'),
        findsOneWidget);
    await t.tap(find.text('All genres'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FlixiePill, 'Shows'));
    await t.pumpAndSettle();
    expect(find.text('Alien: Earth'), findsOneWidget);
    expect(find.text('Alien'), findsNothing);
  });

  testWidgets('clearing the copy dismisses an open genre picker', (t) async {
    final controller = await pumpOfflineLibraryView(t);
    await touchOffline(t, find.byKey(const ValueKey('offline-genre-filter')));
    await t.runAsync(controller.clear);
    await t.pumpAndSettle();
    expect(find.text('Filter by genre'), findsNothing);
    expect(find.text('Your library, ready to go'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(834, 1194)
  ]) {
    testWidgets('genre choices remain reachable at $size with doubled text',
        (t) async {
      await pumpOfflineLibraryView(t, size: size, scale: 2);
      await touchOffline(t, find.byKey(const ValueKey('offline-genre-filter')));
      final scrollable = find.descendant(
          of: find.byType(BottomSheet), matching: find.byType(Scrollable));
      await t.scrollUntilVisible(find.text('Sci-Fi & Fantasy'), 100,
          scrollable: scrollable.first);
      await t.tap(find.text('Sci-Fi & Fantasy'));
      await t.pumpAndSettle();
      expect(
          find.widgetWithText(TextButton, 'Sci-Fi & Fantasy'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
