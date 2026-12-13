import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/offline_library/presentation/widgets/offline_library_cards.dart';
import 'package:flixie_app/features/offline_library/data/offline_poster_store.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'support/offline_library_view_fixture.dart';
import 'support/offline_library_fixture.dart';

void main() {
  testWidgets('a poster saved during refresh replaces its local fallback',
      (t) async {
    final posters = _WarmPosterStore();
    Widget view() => MaterialApp(
        home: Scaffold(
            body: OfflinePoster(path: '/fixture-poster', store: posters)));
    await t.pumpWidget(view());
    await t.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
    posters.saved = true;
    await t.pumpWidget(view());
    await t.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
    expect(posters.reads, 2);
  });
  testWidgets(
      'search, film/show filtering and sorting only project saved titles',
      (t) async {
    final controller =
        await pumpOfflineLibraryView(t, size: const Size(390, 1200));
    await t.enterText(find.byType(TextField), 'odyssey');
    await t.pumpAndSettle();
    expect(find.text('The Odyssey'), findsOneWidget);
    expect(find.text('Alien'), findsNothing);
    await t.tap(find.byTooltip('Clear search'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FlixiePill, 'Shows'));
    await t.pumpAndSettle();
    expect(find.text('Alien: Earth'), findsOneWidget);
    expect(find.text('Alien'), findsNothing);
    await t.tap(find.widgetWithText(FlixiePill, 'All'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(TextButton, 'Sort'));
    await t.pumpAndSettle();
    await t.tap(find.text('Title A–Z'));
    await t.pumpAndSettle();
    expect(find.text('A–Z'), findsOneWidget);
    final cards = t
        .widgetList<OfflineWatchlistCard>(find.byType(OfflineWatchlistCard))
        .toList();
    expect(cards.take(2).map((c) => c.title.title), ['Alien', 'Alien: Earth']);
    final service = controller.service as OfflineFixtureService;
    expect(service.diaryReads, 0);
    expect(service.providerReads, isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'restored service matches appear on the card and details without provider calls',
      (t) async {
    final controller = await pumpOfflineLibraryView(t);
    expect(find.text('On your services'), findsOneWidget);
    expect(find.text('Netflix · Streaming\nPrime Video · Streaming'),
        findsOneWidget);
    await touchOffline(
        t, find.byKey(const ValueKey('offline-title-movie:348')));
    expect(find.text('Saved title details'), findsOneWidget);
    expect(find.text('Netflix'), findsOneWidget);
    expect(find.text('Prime Video'), findsOneWidget);
    expect(find.text('Streaming'), findsNWidgets(2));
    expect(find.text('Your service'), findsNWidgets(2));
    expect(find.text('Apple TV'), findsOneWidget);
    expect(find.text('Rent / Buy'), findsOneWidget);
    expect(find.textContaining('Availability may have changed.'), findsWidgets);
    expect(find.textContaining('Films and episodes aren’t downloaded'),
        findsOneWidget);
    expect(find.text('Watch now'), findsNothing);
    expect(
        (controller.service as OfflineFixtureService).providerReads, isEmpty);
  });

  testWidgets('an empty saved service choice does not highlight other offers',
      (t) async {
    await pumpOfflineLibraryView(t,
        snapshot: offlineViewSnapshot().copyWith(selectedProviderIds: {}));
    expect(find.text('On your services'), findsNothing);
    expect(find.text('Netflix · Streaming'), findsOneWidget);
    await touchOffline(
        t, find.byKey(const ValueKey('offline-title-movie:348')));
    expect(find.text('Your service'), findsNothing);
    expect(find.text('Rent / Buy'), findsOneWidget);
  });

  testWidgets(
      'uncached and wrong-region offers do not claim current availability',
      (t) async {
    await pumpOfflineLibraryView(t,
        snapshot: offlineViewSnapshot(region: 'US'));
    expect(find.text('Provider details not saved'), findsWidgets);
    expect(find.text('Netflix · Streaming'), findsNothing);
    expect(find.text('On your services'), findsNothing);
    await touchOffline(
        t, find.byKey(const ValueKey('offline-title-movie:348')));
    expect(
        find.textContaining('Provider details weren’t saved'), findsOneWidget);
    expect(find.text('Netflix'), findsNothing);
  });

  testWidgets(
      'date-led diary groups viewing dates, keeps undated watches and expands the complete note',
      (t) async {
    final fullNote =
        'A memorable opening. ${List.filled(30, 'More private thoughts.').join(' ')}';
    final entries = [
      MovieWatchEntry.fromJson({
        ...offlineDiaryEntry.toJson(),
        'notes': fullNote,
        'watchedAt': '2026-11-13T00:00:00Z',
        'createdAt': '2026-11-14'
      }),
      MovieWatchEntry.fromJson({
        ...offlineDiaryEntry.toJson(),
        'id': 'older',
        'watchedAt': '2026-10-01T00:00:00Z',
        'notes': null
      }),
      MovieWatchEntry.fromJson({
        ...offlineDiaryEntry.toJson(),
        'id': 'undated',
        'watchedAt': null,
        'notes': null,
        'rating': null
      }),
    ];
    await pumpOfflineLibraryView(t,
        snapshot: offlineViewSnapshot(entries: entries),
        size: const Size(390, 1200));
    await t.tap(find.text('Film diary (3)'));
    await t.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('A memorable opening.'), findsOneWidget);
    expect(find.text('· Rewatch'), findsOneWidget);
    await touchOffline(t, find.text('A memorable opening.'));
    expect(find.text(fullNote), findsOneWidget);
    expect(find.text('Watched with'), findsOneWidget);
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Date not recorded'), 200,
        scrollable: find
            .descendant(
                of: find.byType(CustomScrollView),
                matching: find.byType(Scrollable))
            .first);
    expect(find.text('October 2026'), findsOneWidget);
    expect(find.text('Date not recorded'), findsOneWidget);
    expect(find.text('Not rated'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('unsaved diary state stays distinct from an empty saved diary',
      (t) async {
    await pumpOfflineLibraryView(t,
        snapshot: offlineViewSnapshot(diarySaved: false, entries: []));
    await t.tap(find.text('Film diary (0)'));
    await t.pumpAndSettle();
    expect(find.text('Your diary isn’t saved yet'), findsOneWidget);
    expect(find.text('Your film diary is empty'), findsNothing);
  });

  testWidgets(
      'saved-copy controls preserve cancel and confirmed local clearing',
      (t) async {
    final controller = await pumpOfflineLibraryView(t);
    await t.tap(find.byKey(const ValueKey('offline-copy-details')));
    await t.pumpAndSettle();
    expect(find.text('Your saved copy'), findsOneWidget);
    expect(find.text('Update saved copy'), findsNothing);
    await t.tap(find.text('Clear saved copy'));
    await t.pumpAndSettle();
    await t.tap(find.text('Keep copy'));
    await t.pumpAndSettle();
    expect(controller.snapshot, isNotNull);
    await t.tap(find.byKey(const ValueKey('offline-copy-details')));
    await t.pumpAndSettle();
    await t.tap(find.text('Clear saved copy'));
    await t.pumpAndSettle();
    await t.runAsync(() async {
      await t.tap(find.text('Clear copy'));
      await Future<void>.delayed(Duration.zero);
      await controller.store.read('isolated-fixture', 'queue-drain');
      await Future<void>.delayed(Duration.zero);
    });
    await t.pumpAndSettle();
    expect(controller.snapshot, isNull);
    expect(find.text('Your library, ready to go'), findsOneWidget);
    expect(find.text('Alien'), findsNothing);
  });

  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(834, 1194)
  ]) {
    for (final scale in [1.0, 2.0]) {
      for (final brightness in Brightness.values) {
        testWidgets(
            'equal card height and wrapping at $size / $scale / $brightness',
            (t) async {
          await pumpOfflineLibraryView(t,
              size: size, scale: scale, brightness: brightness);
          final first = find.byKey(const ValueKey('offline-title-movie:348'));
          await t.scrollUntilVisible(first, 100,
              scrollable: find
                  .descendant(
                      of: find.byType(CustomScrollView),
                      matching: find.byType(Scrollable))
                  .first);
          final height = t.getSize(first).height;
          final long = find.byKey(const ValueKey('offline-title-movie:634649'));
          await t.scrollUntilVisible(long, 100,
              scrollable: find
                  .descendant(
                      of: find.byType(CustomScrollView),
                      matching: find.byType(Scrollable))
                  .first);
          expect(t.getSize(long).height, closeTo(height, .1));
          expect(t.takeException(), isNull);
        });
      }
    }
  }
}

class _WarmPosterStore extends OfflinePosterStore {
  bool saved = false;
  int reads = 0;
  @override
  Future<File?> read(String? path) async {
    reads++;
    return saved ? File('assets/images/why-flixie-alien.jpg') : null;
  }
}
