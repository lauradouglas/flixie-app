import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/features/offline_library/data/offline_library_store.dart';
import 'package:flixie_app/features/offline_library/models/offline_library_snapshot.dart';
import 'support/offline_library_fixture.dart';

void main() {
  late Directory directory;
  late OfflineLibraryStore store;
  OfflineLibrarySnapshot copy() => OfflineLibrarySnapshot(
          identity: 'fictional-firebase',
          scope: 'local-test',
          userId: 'fictional-casey',
          region: 'GB',
          savedAt: DateTime.utc(2026, 11, 12),
          diarySavedAt: DateTime.utc(2026, 11, 12),
          titles: OfflineSavedTitle.fromUser(offlineCasey()),
          diary: [
            offlineDiaryEntry
          ],
          availability: {
            'movie:348': OfflineAvailability(
                region: 'GB',
                savedAt: DateTime.utc(2026, 11, 12),
                offers: [offlineOffer(type: 'rent')])
          });
  setUp(() async {
    directory =
        await Directory.systemTemp.createTemp('flixie-offline-fixture-');
    store = OfflineLibraryStore(directory: () async => directory);
  });
  tearDown(() async => directory.delete(recursive: true));

  test(
      'a new store instance restores the full copy, offer types and own companion border',
      () async {
    await store.write(copy(), isCurrent: () => true);
    final restarted = OfflineLibraryStore(directory: () async => directory);
    final result = await restarted.read('local-test', 'fictional-firebase');
    expect(result!.titles.length, 4);
    expect(result.diary.single.notes, offlineDiaryEntry.notes);
    expect(result.diary.single.watchedAtCinema, true);
    expect(result.diary.single.allCompanions.single.profileBadges,
        ['EARLY_ADOPTER']);
    expect(result.availability['movie:348']!.offers.single.isRental, true);
    expect(result.diarySavedAt, DateTime.utc(2026, 11, 12));
    expect(result.guestNames['fictional-memory'], 'Alex');
    expect(result.diary.single.externalInvite, isNull);
    expect(jsonEncode(result.toJson()),
        isNot(contains('fictional-online-invitation')));
    expect(
        await restarted.read('production-test', 'fictional-firebase'), isNull);
    expect(await restarted.read('local-test', 'somebody-else'), isNull);
  });
  test('corrupt or unsupported data is ignored without blocking startup',
      () async {
    await store.write(copy(), isCurrent: () => true);
    final file = directory.listSync(recursive: true).whereType<File>().single;
    await file.writeAsString('{incomplete');
    expect(await store.read('local-test', 'fictional-firebase'), isNull);
    await file.writeAsString(jsonEncode({...copy().toJson(), 'schema': 99}));
    expect(await store.read('local-test', 'fictional-firebase'), isNull);
  });
  test('logout after an in-flight write leaves no private copy', () async {
    final gate = Completer<void>();
    final held = OfflineLibraryStore(directory: () async {
      await gate.future;
      return directory;
    });
    var current = true;
    final saving = held.write(copy(), isCurrent: () => current);
    await Future<void>.delayed(Duration.zero);
    current = false;
    final clearing = held.clear('local-test', 'fictional-firebase');
    gate.complete();
    await saving;
    await clearing;
    expect(await store.read('local-test', 'fictional-firebase'), isNull);
  });
  test('an oversized replacement preserves the previous valid file', () async {
    await store.write(copy(), isCurrent: () => true);
    final huge = copy().copyWith(diary: [
      MovieWatchEntry.fromJson({
        ...offlineDiaryEntry.toJson(),
        'notes': 'x' * (OfflineLibraryStore.maxBytes + 1)
      })
    ]);
    await expectLater(
        store.write(huge, isCurrent: () => true), throwsFormatException);
    expect(
        (await store.read('local-test', 'fictional-firebase'))!
            .diary
            .single
            .notes,
        offlineDiaryEntry.notes);
  });
}
