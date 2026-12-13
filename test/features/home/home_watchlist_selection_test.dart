import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/home/models/home_watchlist_pick.dart';
import 'package:flixie_app/features/home/presentation/home_watchlist_selection.dart';
import 'package:flixie_app/features/movies/models/regional_title_info.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

final now = DateTime(2026, 11, 11, 23);
WatchlistMovieDetails film(int id, [String? release]) =>
    WatchlistMovieDetails(id: id, title: 'Film $id', releaseDate: release);
WatchProvider offer(String type, [int id = 8]) => WatchProvider.fromJson({
      'id': id,
      'providerName': 'Fixture service',
      'availabilityType': type,
    });
HomeWatchlistEvidence data(
        {List<WatchProvider>? offers,
        List<RegionalRelease> releases = const []}) =>
    HomeWatchlistEvidence(
        offers: offers ?? [offer('stream')], releases: releases);
RegionalRelease release(int type, int daysAgo) =>
    RegionalRelease(type, DateTime(2026, 11, 11 - daysAgo), null);

void main() {
  test('new digital and regional cinema releases lead older available saves',
      () {
    final picks = selectHomeWatchlistPicks([
      film(1),
      film(2),
      film(3),
      film(4)
    ], {
      1: data(),
      2: data(offers: [], releases: [release(3, 3)]),
      3: data(offers: [offer('stream')], releases: [release(4, 1)]),
      4: data(offers: [offer('free')]),
    }, selectedProviders: {
      8
    }, now: now);
    expect(picks.map((p) => p.movie.id), [3, 2, 1]);
    expect(picks.map((p) => p.kind), [
      HomeWatchlistKind.included,
      HomeWatchlistKind.cinema,
      HomeWatchlistKind.included
    ]);
    expect(picks[0].label, 'On Fixture service');
    expect(picks[1].label, contains('Check showtimes'));
  });

  test('digital release yesterday outweighs an earlier cinema release', () {
    final picks = selectHomeWatchlistPicks([
      film(1),
      film(2)
    ], {
      1: data(releases: [release(3, 14), release(4, 1)]),
      2: data(releases: [release(3, 3)]),
    }, selectedProviders: {
      8
    }, now: now);
    expect(picks.map((p) => p.movie.id), [1, 2]);
  });

  test('a selected provider and explicit inclusion are required for streaming',
      () {
    expect(
        selectHomeWatchlistPicks([
          film(1),
          film(2)
        ], {
          1: data(offers: [offer('stream', 99)]),
          2: data(offers: [offer('')]),
        }, selectedProviders: {
          8
        }, now: now),
        isEmpty);
  });

  test('Home excludes rent/buy and unselected services, including free offers',
      () {
    final evidence = {
      1: data(offers: [offer('buy')]),
      2: data(offers: [offer('rent')]),
      3: data(offers: [offer('ads')]),
      4: data(offers: [offer('free', 99)]),
    };
    final saved = [film(1), film(2), film(3), film(4)];
    expect(
        selectHomeWatchlistPicks(saved, evidence,
                selectedProviders: {8}, now: now)
            .map((p) => p.movie.id),
        [3]);
    expect(
        selectHomeWatchlistPicks(saved, evidence,
            selectedProviders: {}, now: now),
        isEmpty);
  });

  test(
      'premieres, physical dates and old cinema dates do not prove watchability',
      () {
    final picks = selectHomeWatchlistPicks([
      film(1),
      film(2),
      film(3)
    ], {
      1: data(offers: [], releases: [release(1, 1)]),
      2: data(offers: [], releases: [release(5, 1)]),
      3: data(offers: [], releases: [release(3, 28)]),
    }, selectedProviders: {
      8
    }, now: now);
    expect(picks, isEmpty);
  });

  test('future releases and preorder offers are excluded; regional dates win',
      () {
    final picks = selectHomeWatchlistPicks([
      film(1, '2026-12-01'),
      film(2),
      film(3, '2026-12-01'),
      film(4)
    ], {
      1: data(),
      2: data(offers: [offer('rent')], releases: [release(4, -2)]),
      3: data(releases: [release(3, 0)]),
      4: data(
          offers: [offer('buy')], releases: [release(3, 2), release(4, -2)]),
    }, selectedProviders: {
      8
    }, now: now);
    expect(picks.map((p) => p.movie.id), [3, 4]);
    expect(picks.last.kind, HomeWatchlistKind.cinema);
  });

  test(
      'failed evidence never implies availability and ties preserve save order',
      () {
    final picks = selectHomeWatchlistPicks([
      film(4),
      film(2),
      film(1),
      film(3)
    ], {
      4: const HomeWatchlistEvidence(),
      2: data(),
      1: data(),
      3: data(),
    }, selectedProviders: {
      8
    }, now: now);
    expect(picks.map((p) => p.movie.id), [2, 1, 3]);
  });

  test('cinema window uses calendar days across the spring clock change', () {
    final picks = selectHomeWatchlistPicks([
      film(1)
    ], {
      1: data(
          offers: [],
          releases: [RegionalRelease(3, DateTime(2026, 3, 6), null)]),
    }, selectedProviders: {}, now: DateTime(2026, 4, 3));
    expect(picks, isEmpty,
        reason: 'Exactly 28 calendar days is outside the recent window');
  });

  test(
      'candidate scan is bounded, prioritises recent dates and defers upcoming',
      () {
    final candidates = homeWatchlistCandidates([
      film(1),
      film(2, '2026-12-01'),
      film(3, '1979-05-25'),
      film(4, '2026-11-10'),
      film(5, '2026-02-31'),
      for (var id = 6; id <= 40; id++) film(id),
    ], now: now);
    expect(candidates.length, 24);
    expect(candidates.take(4).map((m) => m.id), [4, 3, 1, 5]);
    expect(candidates.any((m) => m.id == 2), false);
  });
}
