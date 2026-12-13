import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/home/models/home_episode_progress.dart';
import 'package:flixie_app/features/home/presentation/controllers/home_continue_watching_controller.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'support/home_episode_fixture.dart';

const quickShow = ContinueWatchingShow(
    showId: 15621,
    name: 'The Newsroom',
    watchedEpisodes: 2,
    totalEpisodes: 10,
    completionPercent: 20,
    quickProgress: ContinueWatchingQuickProgress(
        episodeId: 3,
        seasonNumber: 1,
        episodeNumber: 3,
        airDate: '2020-01-01',
        seasonWatchedEpisodes: 2,
        seasonTotalEpisodes: 6,
        supportsQuickActions: true));

class CountingEpisodes extends HomeEpisodeServiceFixture {
  int reads = 0;
  @override
  Future<HomeEpisodeSnapshot> load(String owner, int showId) {
    reads++;
    return super.load(owner, showId);
  }
}

void main() {
  test('fresh summary needs zero full-show reads; logging still preflights',
      () async {
    final service = CountingEpisodes();
    final controller = HomeContinueWatchingController(
        currentUserId: () => 'fictional-casey', service: service);
    addTearDown(controller.dispose);
    controller.sync('fictional-casey', 15621, 0, summary: quickShow);
    await Future<void>.delayed(Duration.zero);
    expect(service.reads, 0);
    expect(controller.loading, false);
    expect(controller.supportsQuickActions, true);
    expect(controller.quickProgress?.episodeId, 3);
    // A different device already logged the next episode after the card loaded.
    service.show = episodeFixture(watched: {1, 2, 3});
    final result = await controller.save(3);
    expect(service.reads, 1);
    expect(result?.saved, 0);
    expect(service.writes, isEmpty,
        reason: 'do not log a different next episode');
  });

  test('catch-up loads the catalogue only when opened, then saves and undoes',
      () async {
    final service = CountingEpisodes();
    final controller = HomeContinueWatchingController(
        currentUserId: () => 'fictional-casey', service: service);
    addTearDown(controller.dispose);
    controller.sync('fictional-casey', 15621, 0, summary: quickShow);
    expect(service.reads, 0);
    expect(await controller.ensureDetails(), true);
    expect(await controller.ensureDetails(), true);
    expect(service.reads, 1);
    final result = await controller.save(7);
    expect(service.reads, 2, reason: 'selected range gets a new preflight');
    expect(service.writes, [3, 4, 5, 6, 7]);
    expect(await service.undo(result!.undo, isCurrent: () => true), 5);
    expect(
        service.show.episodes.where((e) => e.watched).map((e) => e.id), [1, 2]);
  });

  test('cached summary is read-only until a matching fresh response arrives',
      () async {
    final service = CountingEpisodes();
    final controller = HomeContinueWatchingController(
        currentUserId: () => 'fictional-casey', service: service);
    addTearDown(controller.dispose);
    controller.sync('fictional-casey', 15621, 0, summary: quickShow.asCached());
    await Future<void>.delayed(Duration.zero);
    expect(controller.supportsQuickActions, false);
    expect(await controller.save(3), isNull);
    expect(await controller.ensureDetails(), false);
    expect(service.reads, 0);
    controller.sync('fictional-casey', 15621, 0, summary: quickShow);
    expect(controller.supportsQuickActions, true);
    expect((await controller.save(3))?.saved, 1);
    expect(service.reads, 1);
    expect(service.writes, [3]);
  });

  test(
      'legacy summary still loads supported details; account change blocks writes',
      () async {
    var owner = 'fictional-casey';
    final service = CountingEpisodes();
    final controller = HomeContinueWatchingController(
        currentUserId: () => owner, service: service);
    addTearDown(controller.dispose);
    controller.sync(owner, 15621, 0);
    await Future<void>.delayed(Duration.zero);
    expect(service.reads, 1);
    expect(controller.supportsQuickActions, true);
    final gate = Completer<void>();
    service.readGate = gate;
    final save = controller.save(3);
    owner = 'fictional-robin';
    controller.sync(owner, 15621, 0, summary: quickShow);
    gate.complete();
    expect(await save, isNull);
    expect(service.writes, isEmpty);
    expect(controller.saving, false);
  });

  test('fresh catalogue capability denial overrides an older summary',
      () async {
    final service = CountingEpisodes()..supported = false;
    final controller = HomeContinueWatchingController(
        currentUserId: () => 'fictional-casey', service: service);
    addTearDown(controller.dispose);
    controller.sync('fictional-casey', 15621, 0, summary: quickShow);
    expect(await controller.ensureDetails(), false);
    expect(controller.supportsQuickActions, false);
    expect(await controller.save(3), isNull);
    expect(service.writes, isEmpty);
  });

  test('malformed or unconfirmed quick progress cannot enable writes', () {
    final base = quickShow.toJson();
    expect(ContinueWatchingShow.fromJson(base).quickProgress?.episodeId, 3);
    for (final patch in [
      {
        'nextEpisode': {
          'id': 3,
          'seasonNumber': 1,
          'episodeNumber': 3,
          'airDate': '2999-01-01'
        }
      },
      {
        'nextEpisode': {
          'id': 3,
          'seasonNumber': 1,
          'episodeNumber': 3,
          'airDate': '2020-02-31'
        }
      },
      {
        'nextEpisode': {
          'id': 0,
          'seasonNumber': 1,
          'episodeNumber': 3,
          'airDate': '2020-01-01'
        }
      },
      {'seasonWatchedEpisodes': 6},
      {'seasonTotalEpisodes': 0},
    ]) {
      expect(
          ContinueWatchingShow.fromJson({
            ...base,
            'quickProgress': {
              ...quickShow.quickProgress!.toJson(),
              ...patch,
            }
          }).quickProgress,
          isNull);
    }
    final unsupported = ContinueWatchingShow.fromJson({
      ...base,
      'quickProgress': {
        ...quickShow.quickProgress!.toJson(),
        'capabilities': {'undated': true}
      }
    });
    expect(unsupported.quickProgress?.supportsQuickActions, false);
    expect(
        ContinueWatchingShow.fromJson({...base}..remove('quickProgress'))
            .quickProgress,
        isNull);
  });
}
