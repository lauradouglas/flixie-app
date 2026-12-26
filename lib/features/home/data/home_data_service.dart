import 'package:flixie_app/core/api/collection_pages.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'package:flixie_app/models/friend_media_interaction.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/features/movies/data/show_service.dart';
import 'package:flixie_app/features/social/data/friend_service.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'recommendation_service.dart';
import 'trending_service.dart';

typedef HomePreview = void Function(
    List<WatchlistMovie> movies, List<Map<String, dynamic>> shows);

/// Home's data dependencies. Existing services retain their caches/coalescing.
class HomeDataService {
  const HomeDataService();
  static int _membershipRead = 0;
  void invalidateContinueWatching() => ShowService.invalidateContinueWatching();
  Future<MovieWatchEntry?> latestDiaryEntry(String userId) =>
      UserService.getLatestDiaryEntry(userId);
  Future<HomeTrendingPage> trending(String scope, {bool refresh = false}) =>
      TrendingService.homeMovies(scope, refresh: refresh);
  Future<List<MovieShort>> trendingDetails(String scope) =>
      TrendingService.homeDetails(scope);
  Future<List<MovieShort>> recommendations(String userId,
          {bool refresh = false}) =>
      RecommendationService.getUserRecommendations(userId, refresh: refresh);
  Future<Set<int>> watchlist(String userId, {HomePreview? onPreview}) async {
    // Earlier servers do not supply savedPreview on the compact profile.
    // Their ordinary membership response also has watched flags and artwork.
    final data = await getCollection(
        '/users/${Uri.encodeComponent(userId)}/watchlists',
        fields: watchlistFields,
        pageSize: onPreview == null ? 5000 : null,
        queryParams: onPreview == null ? {'membershipOnly': 'true'} : null,
        requestScope: 'home-membership:${++_membershipRead}');
    if (data is! Map) {
      throw const FormatException('Invalid saved membership');
    }
    final ids = <int>{};
    final movies = <Map<String, dynamic>>[], shows = <Map<String, dynamic>>[];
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
          if (onPreview != null &&
              row is Map<String, dynamic> &&
              row['userId'] == userId &&
              row['watched'] == false &&
              row[media] is Map<String, dynamic>) {
            (media == 'show' ? shows : movies).add(row);
          }
        }
      }
    }
    if (onPreview != null) {
      int newest(Map<String, dynamic> a, Map<String, dynamic> b) =>
          (b['createdAt'] ?? '')
              .toString()
              .compareTo((a['createdAt'] ?? '').toString());
      onPreview(
          (movies..sort(newest)).take(25).map(WatchlistMovie.fromJson).toList(),
          (shows..sort(newest)).take(4).toList());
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
