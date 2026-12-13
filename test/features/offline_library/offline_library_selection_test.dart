import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/features/offline_library/models/offline_library_snapshot.dart';
import 'package:flixie_app/features/offline_library/presentation/offline_library_selection.dart';

OfflineLibrarySnapshot snapshot(
        {List<MovieWatchEntry> diary = const [],
        Set<int> selectedProviderIds = const {8},
        Map<String, OfflineAvailability> availability = const {}}) =>
    OfflineLibrarySnapshot(
        identity: 'fictional',
        scope: 'fixture',
        userId: 'casey',
        region: 'GB',
        savedAt: DateTime(2026, 11, 14),
        diary: diary,
        availability: availability,
        selectedProviderIds: selectedProviderIds,
        titles: const [
          OfflineSavedTitle(
              id: 348,
              title: 'Alien',
              isShow: false,
              releaseDate: '1979-05-25'),
          OfflineSavedTitle(
              id: 348,
              title: 'Alien: Earth',
              isShow: true,
              releaseDate: '2025-08-12'),
          OfflineSavedTitle(
              id: 129,
              title: 'The Odyssey',
              isShow: false,
              releaseDate: '2026-07-17'),
        ]);

MovieWatchEntry watch(String id, String? day,
        {int movieId = 348, String owner = 'casey', bool removed = false}) =>
    MovieWatchEntry(
        id: id,
        userId: owner,
        movieId: movieId,
        removed: removed,
        watchedAt: day,
        createdAt: '2026-11-14T12:00:00Z');

void main() {
  test('local filters keep movie/show IDs distinct and preserve library order',
      () {
    expect(
        selectOfflineTitles(snapshot(), filter: OfflineTitleFilter.shows)
            .map((t) => t.key),
        ['show:348']);
    expect(selectOfflineTitles(snapshot(), query: ' ALIEN ').map((t) => t.key),
        ['movie:348', 'show:348']);
    expect(
        selectOfflineTitles(snapshot(), sort: OfflineTitleSort.year)
            .map((t) => t.title),
        ['The Odyssey', 'Alien: Earth', 'Alien']);
    expect(
        selectOfflineTitles(snapshot(), sort: OfflineTitleSort.title)
            .map((t) => t.title),
        ['Alien', 'Alien: Earth', 'The Odyssey']);
  });
  test(
      'diary follows viewing day, keeps undated entries and excludes foreign/removed watches',
      () {
    final saved = snapshot(diary: [
      watch('old', '2024-01-01'),
      watch('new', '2026-11-12'),
      watch('unknown', null),
      watch('foreign', '2026-12-01', owner: 'other'),
      watch('removed', '2026-12-01', removed: true)
    ]);
    expect(
        selectOfflineDiary(saved).map((e) => e.id), ['new', 'old', 'unknown']);
    expect(offlineDiaryDay(watch('utc', '2026-11-12T00:00:00Z')),
        DateTime(2026, 11, 12));
  });
  test(
      'rewatches require a known earlier viewing day, not creation order or an unknown date',
      () {
    final entries = [
      watch('later', '2026-11-12'),
      watch('earlier', '2026-10-01'),
      watch('undated', null),
      watch('different', '2026-11-12', movieId: 129)
    ];
    expect(offlineRewatchIds(entries), {'later'});
    expect(
        offlineRewatchIds(
            [watch('same-a', '2026-11-12'), watch('same-b', '2026-11-12')]),
        isEmpty);
  });
  test('foreign-region saved offers do not become local availability', () {
    final saved = snapshot(availability: {
      'movie:348':
          OfflineAvailability(region: 'US', savedAt: DateTime(2026), offers: [
        WatchProvider.fromJson({
          'id': 8,
          'providerName': 'Netflix',
          'availabilityType': 'flatrate'
        })
      ])
    });
    expect(offlineOfferSummary(saved, saved.titles.first),
        'Provider details not saved');
  });
  test('provider types remain explicit including free, ads, rental and unknown',
      () {
    expect(
        offlineOfferType(WatchProvider.fromJson({
          'id': 8,
          'availabilityTypes': ['free', 'ads', 'rent', 'buy']
        })),
        'Free / With ads / Rent / Buy');
    expect(offlineOfferType(WatchProvider.fromJson({'id': 8})),
        'Offer type not confirmed');
    final saved = snapshot(availability: {
      'movie:348':
          OfflineAvailability(region: 'GB', savedAt: DateTime(2026), offers: [
        WatchProvider.fromJson(
            {'id': 9, 'providerName': 'Rent shop', 'availabilityType': 'rent'}),
        WatchProvider.fromJson({
          'id': 8,
          'providerName': 'Netflix',
          'availabilityType': 'flatrate'
        })
      ])
    });
    expect(
        offlineOfferSummary(saved, saved.titles.first), 'Netflix · Streaming');
  });
  test('empty saved offers and missing offers stay distinct', () {
    final saved = snapshot(availability: {
      'movie:348': OfflineAvailability(
          region: 'GB', savedAt: DateTime(2026), offers: const [])
    });
    expect(offlineOfferSummary(saved, saved.titles.first),
        'No saved provider offers');
    expect(offlineOfferSummary(saved, saved.titles.last),
        'Provider details not saved');
  });
  test('restored service choices highlight every matching included offer only',
      () {
    WatchProvider offer(int id, String name, List<String> types) =>
        WatchProvider.fromJson({
          'id': id,
          'providerName': name,
          'availabilityTypes': types,
        });
    final saved =
        OfflineLibrarySnapshot.fromJson(snapshot(selectedProviderIds: {
      8,
      9,
      2,
      3
    }, availability: {
      'movie:348': OfflineAvailability(
          region: 'GB',
          savedAt: DateTime(2026, 11, 13),
          offers: [
            offer(2, 'Apple TV', ['rent', 'buy']),
            offer(8, 'Netflix', ['flatrate']),
            offer(9, 'Prime Video', ['free', 'ads']),
            offer(3, 'Unknown offer', []),
            offer(4, 'Another subscription', ['flatrate']),
            offer(8, 'Netflix', ['flatrate']),
          ]),
    }).toJson());
    final title = saved.titles.first;
    expect(saved.selectedProviderIds, {8, 9, 2, 3});
    expect(offlineOfferSummary(saved, title),
        'Netflix · Streaming\nPrime Video · Free / With ads');
    expect(offlineYourServiceOffers(saved, title).map((p) => p.id), [8, 9, 8]);
    expect(offlineYourServiceOffers(saved, saved.titles[1]), isEmpty);
    expect(
        offlineYourServiceOffers(
            saved.copyWith(selectedProviderIds: {}), title),
        isEmpty);
    expect(
        offlineYourServiceOffers(
            saved.copyWith(availability: {
              title.key: OfflineAvailability(
                  region: 'US',
                  savedAt: DateTime(2026),
                  offers: saved.availability[title.key]!.offers)
            }),
            title),
        isEmpty);
  });
  test(
      'long notes get a readable preview while short and blank notes remain honest',
      () {
    final note =
        'A memorable opening. ${List.filled(30, 'A longer private thought.').join(' ')}';
    expect(offlineNotePreview(note), 'A memorable opening.');
    expect(offlineNotePreview('  Still brilliant.  '), 'Still brilliant.');
    expect(offlineNotePreview('  '), isNull);
  });
}
