import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/home/presentation/home_personal_selection.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';

MovieWatchEntry entry(String? watchedAt,
        {bool removed = false, String? createdAt}) =>
    MovieWatchEntry(
        id: 'fictional-log',
        userId: 'fictional-casey',
        movieId: 348,
        removed: removed,
        watchedAt: watchedAt,
        createdAt: createdAt);

void main() {
  final now = DateTime(2026, 11, 13, 12);
  test('recent means today and the preceding thirteen calendar days', () {
    expect(homeRecentDiaryDay(entry('2026-11-13'), now: now),
        DateTime(2026, 11, 13));
    expect(homeRecentDiaryDay(entry('2026-10-31'), now: now),
        DateTime(2026, 10, 31));
    expect(homeRecentDiaryDay(entry('2026-10-30'), now: now), isNull);
  });
  for (final date in [null, '', 'not-a-date', '2020-04-03', '2026-11-14']) {
    test('old, future and unknown viewing dates stay quiet: $date', () {
      expect(homeRecentDiaryDay(entry(date), now: now), isNull);
    });
  }
  test('recent creation does not promote a backdated or undated log', () {
    for (final watched in [null, '2020-04-03']) {
      expect(
          homeRecentDiaryDay(entry(watched, createdAt: now.toIso8601String()),
              now: now),
          isNull);
    }
  });
  test('removed entries and a future time today never receive a preview', () {
    expect(homeRecentDiaryDay(entry('2026-11-13', removed: true), now: now),
        isNull);
    expect(homeRecentDiaryDay(entry('2026-11-13T15:00:00'), now: now), isNull);
  });
  test('calendar boundaries do not depend on daylight-saving day length', () {
    expect(
        homeRecentDiaryDay(entry('2026-03-16'), now: DateTime(2026, 3, 30, 12)),
        isNull);
    expect(
        homeRecentDiaryDay(entry('2025-12-31'), now: DateTime(2026, 1, 13, 12)),
        DateTime(2025, 12, 31));
  });
}
