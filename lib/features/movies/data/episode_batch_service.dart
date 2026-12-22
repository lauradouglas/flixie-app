import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/show.dart';
import '../models/episode_catch_up.dart';

/// Acknowledges one exact selection or fails as a unit. Never replay a
/// rejected or timed-out batch as individual writes.
class EpisodeBatchService {
  static bool supported(TvShow show, List<TvEpisode> episodes) =>
      show.supportsEpisodeBatch &&
      episodes.isNotEmpty &&
      episodes.length <= 1000 &&
      episodes.map((e) => e.seasonNumber).toSet().length <= 10;

  static Future<EpisodeCatchUpReceipt> save(
      String userId, int showId, List<TvEpisode> episodes,
      {required bool watched,
      DateTime? watchedAt,
      String? undoRevision}) async {
    // Match PostgreSQL's millisecond timestamps, including when Dart's local
    // clock provides microseconds.
    String? instant(DateTime? value) => value == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(value.millisecondsSinceEpoch,
                isUtc: true)
            .toIso8601String();
    final data = await ApiClient.patch(
      '/users/$userId/shows/$showId/episodes/progress',
      body: {
        'episodes': [
          for (final e in episodes)
            {
              'id': e.id,
              'season': e.seasonNumber,
              'number': e.episodeNumber,
              'previous': e.watched ? instant(e.watchedAt) : null
            },
        ],
        if (undoRevision != null) ...{
          'action': 'undo',
          'revision': undoRevision,
          'restoreWatched': watched,
        } else if (watched) ...{
          'action': 'mark',
          'watchedAt': instant(watchedAt),
        } else
          'action': 'clear',
      },
    );
    return EpisodeCatchUpReceipt.parse(data, episodes.map((e) => e.id).toSet(),
        undoRevision: undoRevision);
  }
}
