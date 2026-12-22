import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/show.dart';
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
