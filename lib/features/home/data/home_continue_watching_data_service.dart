import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import '../../movies/models/episode_catch_up.dart';
import '../../movies/models/season_rating_reminder.dart';
import 'package:flixie_app/features/movies/data/season_rating_reminder_store.dart';
import '../models/home_episode_progress.dart';
import '../../movies/data/episode_batch_service.dart';

class HomeContinueWatchingDataService {
  const HomeContinueWatchingDataService();
  static int _revision = 0;
  void invalidate() => _revision++;

  Future<HomeEpisodeSnapshot> load(String userId, int showId) async {
    final data = await ApiClient.get('/shows/id/$showId',
        queryParams: {
          'userId': userId,
          'includeFriendSummary': 'false',
          'includeTrailers': 'false',
        },
        requestScope: 'home-episodes:$_revision');
    if (data is! Map<String, dynamic>) throw StateError('Show unavailable');
    final capabilities = data['episodeProgressCapabilities'];
    return HomeEpisodeSnapshot(TvShow.fromJson(data),
        supportsQuickActions: capabilities is Map &&
            capabilities['undated'] == true &&
            capabilities['conditionalUndo'] == true);
  }

  /// The server rechecks the first gap under lock. Never replay a rejected
  /// or uncertain markNext as a regular mark.
  Future<HomeEpisodeUndo> logNext(String owner, ContinueWatchingShow show,
      {required bool Function() isCurrent}) async {
    final next = show.quickProgress!;
    final episode = TvEpisode(
        id: next.episodeId,
        seasonNumber: next.seasonNumber,
        episodeNumber: next.episodeNumber,
        name: '',
        airDate: next.airDate);
    final data = await ApiClient.patch(
        '/users/$owner/shows/${show.showId}/episodes/progress',
        body: {
          'action': 'markNext',
          'episodes': [
            {
              'id': episode.id,
              'season': episode.seasonNumber,
              'number': episode.episodeNumber,
              'previous': null
            }
          ],
          'watchedAt': null,
        });
    final receipt = EpisodeCatchUpReceipt.parse(data, {episode.id});
    invalidate();
    if (isCurrent()) {
      await SeasonRatingReminderStore.shared.observeNext(
          owner,
          show.showId,
          episode.seasonNumber,
          _completion(show, next, data['completedSeason']),
          isCurrent: isCurrent);
    }
    return HomeEpisodeUndo(owner, show.showId, {episode.id: receipt.revision},
        batch: [episode]);
  }

  // Optional feedback must never invalidate the confirmed save or its Undo.
  SeasonRatingReminder? _completion(ContinueWatchingShow show,
      ContinueWatchingQuickProgress next, Object? value) {
    if (value is! Map ||
        value['seasonNumber'] != next.seasonNumber ||
        show.name.trim().isEmpty) {
      return null;
    }
    final ids = value['episodeIds'], last = value['lastAirDate'];
    if (ids is! List ||
        ids.length > 500 ||
        ids.any((id) => id is! int || id <= 0) ||
        ids.toSet().length != ids.length ||
        !ids.contains(next.episodeId) ||
        last is! String) {
      return null;
    }
    final date = DateTime.tryParse(last), now = DateTime.now();
    if (date == null ||
        date.toIso8601String().split('T').first != last ||
        date.isAfter(DateTime(now.year, now.month, now.day))) {
      return null;
    }
    return SeasonRatingReminder(
        showId: show.showId,
        showTitle: show.name,
        seasonNumber: next.seasonNumber,
        episodeIds: List<int>.from(ids),
        posterPath: value['posterPath'] is String
            ? value['posterPath']
            : show.posterPath,
        completedAt: now);
  }

  Future<String> logBatch(String userId, int showId, List<TvEpisode> episodes,
      {DateTime? watchedAt}) async {
    final receipt = await EpisodeBatchService.save(userId, showId, episodes,
        watched: true, watchedAt: watchedAt);
    invalidate();
    return receipt.revision;
  }

  Future<String> log(String userId, int showId, int episodeId,
      {DateTime? watchedAt}) async {
    final data = await ApiClient.patch(
        '/users/$userId/shows/$showId/episodes/$episodeId/progress',
        body: {
          'watched': true,
          'recordWatchDate': watchedAt != null,
          if (watchedAt != null)
            'watchedAt': watchedAt.toUtc().toIso8601String(),
        });
    final progress = data is Map ? data['progress'] : null;
    final revision = progress is Map ? progress['updatedAt'] : null;
    if (revision is! String || DateTime.tryParse(revision) == null) {
      throw StateError('Save could not be confirmed');
    }
    invalidate();
    return revision;
  }

  /// Undo can outlive the Home card (for example after completing the show).
  /// The server's revision guard preserves any subsequent edits elsewhere.
  Future<int> undo(HomeEpisodeUndo change,
      {required bool Function() isCurrent}) async {
    final restoredIds = <int>[];
    final batch = change.batch;
    if (batch != null) {
      if (!isCurrent()) return 0;
      try {
        final receipt = await EpisodeBatchService.save(
            change.userId, change.showId, batch,
            watched: false, undoRevision: change.revisions.values.first);
        restoredIds.addAll(receipt.episodeIds);
        invalidate();
      } catch (_) {
        // Never replay an uncertain Undo as unconditional writes.
        return 0;
      }
    } else {
      for (final entry in change.revisions.entries) {
        if (!isCurrent()) break;
        try {
          final data = await ApiClient.patch(
              '/users/${change.userId}/shows/${change.showId}/episodes/${entry.key}/progress',
              body: {'watched': false, 'expectedUpdatedAt': entry.value});
          if (data is Map && data['applied'] == true) {
            restoredIds.add(entry.key);
            invalidate();
          }
        } catch (_) {
          // Only confirmed restores contribute to the result.
        }
      }
    }
    if (restoredIds.isNotEmpty && isCurrent()) {
      await SeasonRatingReminderStore.shared.invalidateEpisodes(
          change.userId, change.showId, restoredIds,
          isCurrent: isCurrent);
    }
    return restoredIds.length;
  }
}
