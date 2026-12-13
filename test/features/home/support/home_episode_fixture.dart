import 'dart:async';
import 'package:flixie_app/features/home/data/home_continue_watching_data_service.dart';
import 'package:flixie_app/features/home/models/home_episode_progress.dart';
import 'package:flixie_app/models/show.dart';

TvShow episodeFixture({Set<int> watched = const {1, 2}, int count = 10}) =>
    TvShow(id: 15621, name: 'The Newsroom', episodes: [
      for (var i = 1; i <= count; i++)
        TvEpisode(
            id: i,
            seasonNumber: i <= 6 ? 1 : 2,
            episodeNumber: i <= 6 ? i : i - 6,
            name: 'Hidden episode title $i',
            airDate: '2020-01-01',
            watched: watched.contains(i)),
    ]);

class HomeEpisodeServiceFixture extends HomeContinueWatchingDataService {
  TvShow show = episodeFixture();
  bool supported = true, failLoad = false;
  Set<int> failures = {};
  final writes = <int>[];
  final dates = <DateTime?>[];
  HomeEpisodeUndo? undone;
  Completer<void>? readGate, writeGate;
  @override
  Future<HomeEpisodeSnapshot> load(String owner, int showId) async {
    await readGate?.future;
    if (failLoad) throw StateError('Fictional offline service');
    return HomeEpisodeSnapshot(show, supportsQuickActions: supported);
  }

  @override
  Future<String> log(String owner, int showId, int episodeId,
      {DateTime? watchedAt}) async {
    writes.add(episodeId);
    dates.add(watchedAt);
    await writeGate?.future;
    if (failures.contains(episodeId)) throw StateError('Fictional save failed');
    final episode = show.episodes.firstWhere((e) => e.id == episodeId);
    show = show
        .withEpisodeProgress({episodeId: episode.withWatched(true, watchedAt)});
    return '2026-11-12T12:00:00.000Z';
  }

  @override
  Future<int> undo(HomeEpisodeUndo change,
      {required bool Function() isCurrent}) async {
    if (!isCurrent()) return 0;
    undone = change;
    show = show.withEpisodeProgress({
      for (final e in show.episodes)
        if (change.revisions.containsKey(e.id)) e.id: e.withWatched(false, null)
    });
    return change.revisions.length;
  }
}
