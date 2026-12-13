import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/features/home/models/home_episode_progress.dart';
import 'package:flixie_app/features/home/presentation/controllers/home_continue_watching_controller.dart';
import 'support/home_episode_fixture.dart';

void main() {
  test('range crosses a season and skips watched gaps', () {
    final progress = HomeEpisodeProgress(episodeFixture(watched: {1, 2, 4}));
    expect(progress.next!.id, 3);
    expect(progress.rangeTo(7).map((e) => e.id), [3, 4, 5, 6, 7]);
    expect(progress.changesTo(7).map((e) => e.id), [3, 5, 6, 7]);
    expect(HomeEpisodeProgress.code(progress.rangeTo(7).last), 'S2 E1');
  });
  for (final date in [null, '2999-01-01', 'not-a-date']) {
    test('unknown/future first episode blocks later entries: $date', () {
      final source = episodeFixture();
      final show = source.withEpisodeProgress({
        3: TvEpisode(
            id: 3,
            seasonNumber: 1,
            episodeNumber: 3,
            name: 'Do not guess',
            airDate: date)
      });
      final progress = HomeEpisodeProgress(show);
      expect(progress.next, isNull);
      expect(progress.catchUpOptions, isEmpty);
      expect(progress.changesTo(7), isEmpty);
    });
  }
  test('specials and missing episode identities are excluded', () {
    final show = TvShow(id: 1, name: 'Fixture', episodes: [
      const TvEpisode(
          id: 0, seasonNumber: 1, episodeNumber: 1, name: 'Missing'),
      const TvEpisode(
          id: 99, seasonNumber: 0, episodeNumber: 1, name: 'Special'),
      ...episodeFixture().episodes
    ]);
    expect(HomeEpisodeProgress(show).next!.id, 3);
  });
  test(
      'fresh read avoids logging episodes added elsewhere; undated stays undated',
      () async {
    final service = HomeEpisodeServiceFixture();
    final c = HomeContinueWatchingController(
        currentUserId: () => 'casey', service: service);
    addTearDown(c.dispose);
    c.sync('casey', 15621, 0);
    await Future<void>.delayed(Duration.zero);
    service.show = episodeFixture(watched: {1, 2, 3, 4});
    final result = await c.save(7);
    expect(service.writes, [5, 6, 7]);
    expect(service.dates, everyElement(isNull));
    expect(result!.undo.revisions.keys, [5, 6, 7]);
    expect(HomeEpisodeProgress(c.snapshot!.show).next!.id, 8);
  });
  test('partial save retains only confirmed successes for Undo', () async {
    final service = HomeEpisodeServiceFixture()..failures = {4};
    final c = HomeContinueWatchingController(
        currentUserId: () => 'casey', service: service);
    addTearDown(c.dispose);
    c.sync('casey', 15621, 0);
    await Future<void>.delayed(Duration.zero);
    final result = await c.save(7);
    expect(result!.saved, 4);
    expect(result.failed, 1);
    expect(result.undo.revisions.keys, [3, 5, 6, 7]);
    expect(HomeEpisodeProgress(c.snapshot!.show).next!.id, 4);
  });
  test('double tap cannot duplicate an in-flight save', () async {
    final service = HomeEpisodeServiceFixture();
    final c = HomeContinueWatchingController(
        currentUserId: () => 'casey', service: service);
    addTearDown(c.dispose);
    c.sync('casey', 15621, 0);
    await Future<void>.delayed(Duration.zero);
    service.writeGate = Completer<void>();
    final save = c.save(3);
    await Future<void>.delayed(Duration.zero);
    expect(await c.save(3), isNull);
    service.writeGate!.complete();
    await save;
    expect(service.writes, [3]);
  });
  test('account change stops the remainder of a catch-up save', () async {
    String? owner = 'casey';
    final service = HomeEpisodeServiceFixture();
    final c = HomeContinueWatchingController(
        currentUserId: () => owner, service: service);
    addTearDown(c.dispose);
    c.sync(owner, 15621, 0);
    await Future<void>.delayed(Duration.zero);
    service.writeGate = Completer<void>();
    final save = c.save(7);
    await Future<void>.delayed(Duration.zero);
    owner = null;
    c.sync(null, 15621, 0);
    service.writeGate!.complete();
    expect(await save, isNull);
    expect(service.writes, [3]);
    expect(c.snapshot, isNull);
  });
  test('older backend cannot receive unsupported quick writes', () async {
    final service = HomeEpisodeServiceFixture()..supported = false;
    final c = HomeContinueWatchingController(
        currentUserId: () => 'casey', service: service);
    addTearDown(c.dispose);
    c.sync('casey', 15621, 0);
    await Future<void>.delayed(Duration.zero);
    expect(await c.save(3), isNull);
    expect(service.writes, isEmpty);
  });
}
