import 'package:flixie_app/core/api/collection_pages.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/data/search_service.dart';
import 'package:flixie_app/features/movies/data/show_service.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/models/favorite_movie.dart';
import 'package:flixie_app/models/friend_recommendation.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/watched_movie.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../models/watchlist_snapshot.dart';
import 'watchlist_batches.dart';

/// API access used by Watchlist loading. Inject a fake for controller tests.
class WatchlistDataService {
  const WatchlistDataService();
  static int _savedTitlesRead = 0;

  /// Filters, counts and bulk actions use the whole list. Keep pages private
  /// until the last one succeeds, including during offline refresh.
  Future<WatchlistSnapshot> getSavedTitles(String owner,
      {required bool Function() current}) async {
    // Superseding reads after an edit must never join older in-flight GETs.
    final scope = 'watchlist:${++_savedTitlesRead}';
    final movies = <WatchlistMovie>[];
    final shows = <Map<String, dynamic>>[];
    final watched = <int>{};
    String? cursor;
    do {
      final data =
          await ApiClient.get('/users/${Uri.encodeComponent(owner)}/watchlists',
              queryParams: {
                'includeDetails': 'true',
                'view': 'saved',
                if (cursor != null) 'cursor': cursor,
              },
              requestScope: scope);
      if (!current()) throw StateError('Saved title read cancelled');
      if (data is! Map) throw const FormatException('Invalid saved titles');
      // Earlier servers ignore view=saved and return one detailed snapshot.
      if (cursor == null &&
          !data.containsKey('nextCursor') &&
          !data.containsKey('ownerId')) {
        final all = await getCollection(
            '/users/${Uri.encodeComponent(owner)}/watchlists',
            queryParams: const {'includeDetails': 'true', 'view': 'saved'},
            fields: watchlistFields,
            requestScope: scope,
            current: current,
            firstPage: data);
        return WatchlistSnapshot.fromJson(all as Map, owner);
      }
      if (data['ownerId'] != owner || !data.containsKey('nextCursor')) {
        throw const FormatException('Invalid saved title page');
      }
      final page = WatchlistSnapshot.fromJson(data, owner);
      for (final entry in page.movies) {
        if (shows.isNotEmpty ||
            (movies.isNotEmpty && entry.movieId <= movies.last.movieId)) {
          throw const FormatException('Out of order saved movie');
        }
        movies.add(entry);
      }
      for (final entry in page.shows) {
        if (shows.isNotEmpty && entry['showId'] <= shows.last['showId']) {
          throw const FormatException('Out of order saved show');
        }
        shows.add(entry);
      }
      watched.addAll(page.watchedMovieIds);
      final next = data['nextCursor'];
      if (next == null) break;
      final expected = page.shows.isNotEmpty
          ? 'show:${page.shows.last['showId']}'
          : page.movies.isNotEmpty
              ? 'movie:${page.movies.last.movieId}'
              : null;
      if (next is! String || next != expected) {
        throw const FormatException('Invalid saved title cursor');
      }
      cursor = next;
    } while (true);
    return WatchlistSnapshot(movies, shows, watched);
  }

  Future<Set<int>> getNewlyAvailableMovies(String date) async {
    final response = await ApiClient.get(
        '/availability-alerts/movies?date=${Uri.encodeQueryComponent(date)}');
    if (response is! Map ||
        response['date'] != date ||
        response['movieIds'] is! List) {
      throw const FormatException('Invalid availability response');
    }
    final ids = response['movieIds'] as List;
    if (ids.any((id) => id is! int || id <= 0)) {
      throw const FormatException('Invalid availability movie IDs');
    }
    return ids.cast<int>().toSet();
  }

  Future<List<MovieShort>> searchTitles(String query) async {
    final response = await SearchService.search(query);
    return [
      for (final item in response.results)
        if (item.movie case final movie?)
          movie
        else if (item.show case final show?)
          MovieShort(
              id: show.id,
              mediaType: 'show',
              name: show.name,
              poster: show.posterPath,
              releaseDate: show.firstAirDate,
              voteAverage: show.voteAverage,
              runtime: show.episodeRuntime),
    ];
  }

  Future<void> addShowToWatchlist(String owner, int id) =>
      ShowService.addToWatchlist(owner, id);

  Future<dynamic> getExperienceFits({required Map<String, dynamic> body}) =>
      ApiClient.post('/recommendations/watchlist-fit',
          logRequestBody: false, body: {...body, 'batch': true});

  Future<Map<int, FriendRecommendationResponse>> getMovieFriends(
    Iterable<int> ids, {
    required bool Function() isCurrent,
    required void Function(Map<int, FriendRecommendationResponse>) onProgress,
  }) =>
      MovieService().getFriendRecommendations(ids,
          isCurrent: isCurrent, onProgress: onProgress);

  Future<Map<int, FriendRecommendationResponse>> getShowFriends(
    Iterable<int> ids, {
    required bool Function() isCurrent,
    required void Function(Map<int, FriendRecommendationResponse>) onProgress,
  }) =>
      ShowService.getFriendRecommendations(ids,
          isCurrent: isCurrent, onProgress: onProgress);

  Future<List<WatchProvider>> getSavedProviders(String userId) =>
      UserService.getViewerWatchProviders(userId);
  void invalidateSavedProviders() => UserService.clearViewerProviders();
  TvShow? cachedShow(int id) => ShowService.cachedSummary(id);
  Future<List<TvShow>> getShows(List<int> ids) =>
      ShowService.getShowsByIds(ids);
  Future<TvShow> getShow(int id) => ShowService.getShowById(id);
  Future<ClearedFilms> clearWatched(List<int> movieIds) =>
      clearWatchedBatch(movieIds);

  Future<WatchlistMovie> addToWatchlist(String userId, int movieId) =>
      UserService.addToWatchlist(userId, movieId);
  Future<WatchlistMovie> removeFromWatchlist(String userId, int movieId) =>
      UserService.removeFromWatchlist(userId, movieId);
  Future<WatchedMovie?> addToWatched(String userId, int movieId) =>
      UserService.addToWatched(userId, movieId);
  Future<List<FavoriteMovie>> movieFavourites(String owner) async {
    final rows = await ApiClient.get(
        '/users/${Uri.encodeComponent(owner)}/movie/favorites');
    return [
      for (final row in rows as List)
        if (row is Map<String, dynamic> && row['userId'] == owner)
          FavoriteMovie.fromJson(row)
        else
          throw const FormatException('Invalid favourite movie')
    ];
  }

  Future<FavoriteMovie> addToFavorites(String userId, int movieId) =>
      UserService.addToFavorites(userId, movieId);
  Future<MovieWatchEntry> logMovieWatch(
          String userId, LogMovieWatchRequest request) =>
      UserService.logMovieWatch(userId, request);
  Future<dynamic> removeShowFromWatchlist(String userId, int showId) =>
      ShowService.removeFromWatchlist(userId, showId);
}
