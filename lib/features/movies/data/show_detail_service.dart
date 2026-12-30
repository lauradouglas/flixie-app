import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/core/api/api_client.dart';
import '../models/episode_catch_up.dart';
import 'package:flixie_app/models/movie_list.dart';
import 'package:flixie_app/features/movies/data/media_review_service.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'show_service.dart';
import '../models/title_video.dart';
import 'title_video_service.dart';

/// Injectable access to the existing TV APIs; cache ownership stays in services.
class ShowDetailService {
  const ShowDetailService();

  Future<void> setEpisodeReminder(
      String viewer, int showId, bool enabled) async {
    final result = await ApiClient.put(
        '/shows/$showId/episode-reminder?userId=${Uri.encodeComponent(viewer)}',
        body: {'enabled': enabled});
    if (result is! Map ||
        result['showId'] != showId ||
        result['enabled'] != enabled) {
      throw const FormatException('Unconfirmed episode reminder');
    }
  }

  Future<EpisodeCatchUpReceipt> catchUp(
      String viewer, int showId, EpisodeRange range,
      {EpisodeCatchUpReceipt? undo}) async {
    final expected = undo?.episodeIds ?? range.changes.map((e) => e.id).toSet();
    final data = await ApiClient.post(
        '/users/$viewer/shows/$showId/episode-catch-up',
        logRequestBody: false,
        timeout: const Duration(seconds: 45),
        body: {
          'episodeIds': expected.toList(),
          if (undo == null) ...{
            'action': 'mark',
            'seasonNumber': range.end.seasonNumber,
            'episodeNumber': range.end.episodeNumber,
            'episodeId': range.end.id,
          } else ...{
            'action': 'undo',
            'revision': undo.revision
          }
        });
    return EpisodeCatchUpReceipt.parse(data, expected,
        undoRevision: undo?.revision);
  }

  Future<List<TitleVideo>> extras(int id, String region) =>
      const TitleVideoService().get(id, isShow: true, region: region);

  Future<TvShow> summary(int id) => ShowService.getShowSummary(id);

  /// Use a warm public preview immediately. On a cold open give the season
  /// index a short head start, with an immediate fallback if it fails.
  Future<TvShow?> preview(int id,
      {required Future<void> details, required bool Function() needed}) async {
    final cached = ShowService.cachedSummary(id, forDetail: true);
    if (cached != null) return cached;
    await details.timeout(const Duration(milliseconds: 150), onTimeout: () {});
    if (!needed()) return null;
    return summary(id);
  }

  Future<TvShow> details(int id, String? viewer) => ShowService.getShowById(id,
      userId: viewer,
      seasonIndex: true,
      includeFriendSummary: false,
      includeTrailers: false);

  Future<TvSeason> season(int showId, TvSeason index) async {
    final data =
        await ApiClient.get('/shows/$showId/seasons/${index.seasonNumber}');
    if (data is! Map<String, dynamic> || data['showId'] != showId) {
      throw StateError('Season unavailable');
    }
    return index.resolve(data);
  }

  Future<List<WatchProvider>> providers(int id, String region) =>
      ShowService.getShowWatchProviders(id, region);
  Future<TvShowCredits> credits(int id) =>
      ShowService.getShowCredits(id, preview: true);
  Future<TitleReviewPage> reviews(int id, String? viewer) =>
      ShowService.getShowReviews(id, userId: viewer);
  void invalidateViewerProviders() => UserService.clearViewerProviders();
  Future<List<WatchProvider>> userProviders(String viewer) =>
      UserService.getViewerWatchProviders(viewer);
  Future<Map<String, dynamic>?> rating(int id, String viewer) =>
      ShowService.getUserShowRating(id, viewer);
  Future<TvShowFriendSummary?> friends(int id) =>
      ShowService.getFriendSummary(id);
  Future<List<MovieList>> containingLists(String viewer, int id) =>
      UserService.getMyListsContainingMedia(viewer, id, isShow: true);
}
