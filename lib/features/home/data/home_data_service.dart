import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'package:flixie_app/models/friend_media_interaction.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/features/movies/data/show_service.dart';
import 'package:flixie_app/features/social/data/friend_service.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'recommendation_service.dart';
import 'trending_service.dart';

/// Home's data dependencies. Existing services retain their caches/coalescing.
class HomeDataService {
  const HomeDataService();
  static int _membershipRead = 0;
  void invalidateContinueWatching() => ShowService.invalidateContinueWatching();
  Future<MovieWatchEntry?> latestDiaryEntry(String userId) =>
      UserService.getLatestDiaryEntry(userId);
  Future<List<MovieShort>> trending({bool refresh = false}) =>
      TrendingService.getHomeTrendingMovies(refresh: refresh);
  Future<List<MovieShort>> trendingDetails({bool refresh = false}) =>
      TrendingService.getTrendingMovies(refresh: refresh);
  Future<List<MovieShort>> recommendations(String userId,
          {bool refresh = false}) =>
      RecommendationService.getUserRecommendations(userId, refresh: refresh);
  Future<Set<int>> watchlist(String userId) async {
    final data = await ApiClient.get(
        '/users/${Uri.encodeComponent(userId)}/watchlists',
        requestScope: 'home-membership:${++_membershipRead}');
    if (data is! Map) {
      throw const FormatException('Invalid saved membership');
    }
    final ids = <int>{};
    for (final media in ['movie', 'show']) {
      final rows = data['${media}WatchlistWithWatchedStatus'] ??
          data['${media}Watchlist'];
      if (rows is! List) {
        throw const FormatException('Incomplete saved membership');
      }
      for (final row in rows) {
        if (row is! Map ||
            row['${media}Id'] is! int ||
            row['${media}Id'] <= 0 ||
            (row['userId'] != null && row['userId'] != userId)) {
          throw const FormatException('Invalid saved membership');
        }
        if (row['removed'] != true) {
          final id = row['${media}Id'] as int;
          ids.add(media == 'show' ? -id : id);
        }
      }
    }
    return ids;
  }

  Future<List<ContinueWatchingShow>> continueWatching(String userId,
          {int limit = 10}) =>
      ShowService.getContinueWatching(userId, limit: limit);
  Future<List<FriendMediaInteraction>> friends(String userId, int movieId) =>
      FriendService.getFriendsMovieInteractions(userId, movieId);
  Future<List<FriendMediaInteraction>> showFriends(String userId, int showId) =>
      FriendService.getFriendsShowInteractions(userId, showId);
}
