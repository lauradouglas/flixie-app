import 'package:flixie_app/core/api/collection_pages.dart';
import 'package:flixie_app/features/movies/data/movie_friend_rows.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'package:flixie_app/models/movie_list.dart';
import 'package:flixie_app/models/movie_list_membership.dart';
import 'package:flixie_app/models/movie_friend_list_entry.dart';
import 'package:flixie_app/models/movie_list_movie.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/movie_wrapped.dart';
import 'package:flixie_app/models/review.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/models/show_list.dart';
import 'package:flixie_app/models/show_watch_entry.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/referral_summary.dart';

import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/favorite_movie.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flixie_app/models/watched_movie.dart';
import 'package:flixie_app/models/movie_rating.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/core/utils/activity_feed_ranking.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/signup_platform.dart';
import 'library_pages.dart';

typedef DiaryRead = ({
  List<MovieWatchEntry> entries,
  Set<String> rewatches,
  bool complete,
});

class UserService {
  static Future<ReferralSummary> getMyReferral() async {
    final data = await ApiClient.get('/users/me/referral');
    return ReferralSummary.fromJson(data as Map<String, dynamic>);
  }

  static Future<({String code, String username})> resolveReferral(
      String value) async {
    final data = await ApiClient.get(
      '/referrals/resolve/${Uri.encodeComponent(value.trim())}',
      authenticated: false,
    ) as Map<String, dynamic>;
    return (code: data['code'] as String, username: data['username'] as String);
  }

  static Future<String> lookupReferralUsername(String code) async {
    final normalizedCode = code.trim().toUpperCase();
    final data = await ApiClient.get(
      '/referrals/${Uri.encodeComponent(normalizedCode)}',
      authenticated: false,
    );
    return (data as Map<String, dynamic>)['username'] as String;
  }

  static Future<User> completeUserSetup(String userId) async {
    final data = await ApiClient.post(
      '/users/$userId/setup-complete',
      body: {'status': true},
    );
    return User.fromJson(data as Map<String, dynamic>);
  }

  static const List<String> _movieWatchlistSuffixCandidates = [
    '/movie/watchlist',
  ];
  static String? _resolvedMovieWatchlistSuffix;

  static Future<T> _withMovieWatchlistBasePath<T>(
    String userId,
    Future<T> Function(String basePath) action,
  ) async {
    final suffixes = <String>[
      if (_resolvedMovieWatchlistSuffix != null) _resolvedMovieWatchlistSuffix!,
      ..._movieWatchlistSuffixCandidates
          .where((s) => s != _resolvedMovieWatchlistSuffix),
    ];

    ApiException? last404;
    for (final suffix in suffixes) {
      final basePath = '/users/$userId$suffix';
      try {
        final result = await action(basePath);
        _resolvedMovieWatchlistSuffix = suffix;
        return result;
      } on ApiException catch (e) {
        if (e.statusCode == 404) {
          last404 = e;
          continue;
        }
        rethrow;
      }
    }

    throw last404 ??
        const ApiException(
          statusCode: 404,
          message: 'Movie watchlist endpoint not found for this backend.',
        );
  }

  static const List<String> _movieListSuffixCandidates = [
    '/lists',
  ];
  static String? _resolvedMovieListSuffix;

  static Future<T> _withMovieListsBasePath<T>(
    String userId,
    Future<T> Function(String basePath) action,
  ) async {
    final suffixes = <String>[
      if (_resolvedMovieListSuffix != null) _resolvedMovieListSuffix!,
      ..._movieListSuffixCandidates.where((s) => s != _resolvedMovieListSuffix),
    ];

    ApiException? last404;
    for (final suffix in suffixes) {
      final basePath = '/users/$userId$suffix';
      try {
        final result = await action(basePath);
        _resolvedMovieListSuffix = suffix;
        return result;
      } on ApiException catch (e) {
        if (e.statusCode == 404) {
          last404 = e;
          continue;
        }
        rethrow;
      }
    }

    throw last404 ??
        const ApiException(
          statusCode: 404,
          message: 'Movie lists endpoint not found for this backend.',
        );
  }

  static Future<User> createUser(Map<String, dynamic> body) async {
    final profileBody = <String, dynamic>{
      'termsAccepted': body['termsAccepted'],
      'signupPlatform': currentSignupPlatform.name,
      'communitySharing': body['communitySharing'] ?? true,
      'firstName': body['firstName'],
      'lastName': body['lastName'],
      'username': body['username'],
      'email': body['email'],
      'bio': body['bio'] ?? '',
      'countryId': body['countryId'],
      'languageId': body['languageId'],
      if (body['referralCode'] != null) 'referralCode': body['referralCode'],
    };
    final data = await ApiClient.post('/users/', body: profileBody);
    return User.fromJson(data as Map<String, dynamic>);
  }

  static Future<List<Map<String, dynamic>>> getUserWatchedShows(
      String userId) async {
    final data =
        await getCollection('/users/$userId/shows/watched', pageSize: 500);
    return (data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  static Future<User> getUserById(String id) async {
    final data = await readLibrary('/users/$id', id: id);
    return User.fromJson(data as Map<String, dynamic>);
  }

  static Future<User> getUserByUsername(String username) async {
    final encodedUsername = Uri.encodeComponent(username);
    final data = await ApiClient.get('/users/username/$encodedUsername');
    return User.fromJson(data as Map<String, dynamic>);
  }

  static Future<List<User>> searchUsers(String query) async {
    final data = await ApiClient.get(
      '/users/search',
      queryParams: {'q': query},
    );
    return (data as List<dynamic>)
        .map((e) => User.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<User> getStartupUserByExternalId(String externalId) =>
      getUserByExternalId(externalId, profileOnly: true);

  static Future<User> getUserByExternalId(String externalId,
      {bool profileOnly = false, String? libraryInfo}) async {
    apiLogger.d('GET /users/external-id/$externalId');
    try {
      final data = await readLibrary('/users/external-id/$externalId',
          externalId: externalId,
          query: {
            if (profileOnly) 'profileOnly': 'true',
            if (libraryInfo != null) 'libraryInfo': libraryInfo,
          });
      if (data == null) {
        throw const ApiException(
            statusCode: 404, message: 'Profile not found.');
      }
      apiLogger.i('User data received: ${data['username']}');
      return User.fromJson(data);
    } catch (e) {
      apiLogger.e('Error fetching user by externalId: $e');
      rethrow;
    }
  }

  static Future<bool> usernameExists(String username) async {
    final data = await ApiClient.get(
      usernameAvailabilityPath(username),
      // Anonymous signup still works; signed-in owners can claim reservations.
      authenticated: true,
    );
    return data as bool;
  }

  static String usernameAvailabilityPath(String username) =>
      '/users/${Uri.encodeComponent(username)}/exists';

  /// Updates a single field on the user via PUT /users/:userId.
  static Future<User> updateUserField(
      String userId, String field, dynamic value) async {
    final data = await ApiClient.put(
      '/users/$userId',
      body: {field: value},
    );
    return User.fromJson(data as Map<String, dynamic>);
  }

  static Future<User> updateUser(Map<String, dynamic> body) async {
    final data = await ApiClient.put('/users/update', body: body);
    return User.fromJson(data as Map<String, dynamic>);
  }

  static Future<User> updateEmail(Map<String, dynamic> body) async {
    final data = await ApiClient.put('/users/update/email', body: body);
    return User.fromJson(data as Map<String, dynamic>);
  }

  static Future<void> deleteUser(String externalId) async {
    await ApiClient.delete('/users/external-id/$externalId');
  }

  static Future<({List<ActivityListItem> items, String? nextCursor})>
      getUserActivityPage(String userId,
          {String filter = 'all', String? cursor}) async {
    final query = Uri(queryParameters: {
      'limit': '20',
      'filter': filter,
      if (cursor != null) 'cursor': cursor
    }).query;
    final data = await ApiClient.get('/users/$userId/activity?$query')
        as Map<String, dynamic>;
    return (
      items: (data['items'] as List)
          .map((item) =>
              ActivityListItem.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList(),
      nextCursor: data['nextCursor'] as String?
    );
  }

  static Future<List<ActivityListItem>> getUserActivity(String userId) async {
    final data = await ApiClient.get('/users/$userId/activity');
    final activities = (data as List<dynamic>)
        .map((e) => ActivityListItem.fromJson(e as Map<String, dynamic>))
        .toList();
    return rankActivitiesForFeed(activities);
  }

  static Future<User> updateIconColor(String userId, int iconColorId) async {
    final data = await ApiClient.post(
      '/users/$userId/icon-color',
      body: {'colorId': iconColorId},
    );
    return User.fromJson(data as Map<String, dynamic>);
  }

  static Future<List<dynamic>> addFavoriteGenres(
      String userId, List<int> genreIds) async {
    final result = await ApiClient.post(
      '/users/$userId/genres/favorites',
      body: {'genreIds': genreIds},
    );
    return result as List<dynamic>;
  }

  static Future<List<Review>> getMovieReviews(int movieId) async {
    final data = await ApiClient.get('/users/movie/$movieId/reviews');
    return (data as List<dynamic>)
        .map((e) => Review.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ---- Movie List Management -----------------------------------------------

  static Future<WatchlistMovie> addToWatchlist(
      String userId, int movieId) async {
    final data = await _withMovieWatchlistBasePath(
      userId,
      (basePath) => ApiClient.post(
        '$basePath/$movieId',
        body: {},
      ),
    );

    if (data == null) {
      throw Exception('API returned null response');
    }
    return WatchlistMovie.fromJson(data as Map<String, dynamic>);
  }

  static Future<WatchlistMovie> removeFromWatchlist(
      String userId, int movieId) async {
    final data = await _withMovieWatchlistBasePath(
      userId,
      (basePath) => ApiClient.delete('$basePath/$movieId'),
    );

    if (data == null) {
      throw Exception('API returned null response');
    }
    return WatchlistMovie.fromJson(data as Map<String, dynamic>);
  }

  static Future<WatchedMovie?> addToWatched(String userId, int movieId) async {
    apiLogger.d('POST /users/$userId/movie/watched/$movieId');
    final data = await ApiClient.post(
      '/users/$userId/movie/watched/$movieId',
      body: {},
    );

    if (data == null) {
      apiLogger.w('API returned null response for addToWatched');
      return null;
    }
    return WatchedMovie.fromJson(data as Map<String, dynamic>);
  }

  static Future<WatchedMovie?> removeFromWatched(
      String userId, int movieId) async {
    apiLogger.d('DELETE /users/$userId/movie/watched/$movieId');
    final data =
        await ApiClient.delete('/users/$userId/movie/watched/$movieId');

    if (data == null) {
      apiLogger.w('API returned null response for removeFromWatched');
      return null;
    }
    return WatchedMovie.fromJson(data as Map<String, dynamic>);
  }

  static Future<List<WatchedMovie>> getUserWatchedMovies(String userId) async {
    apiLogger.d('GET /users/$userId/movies/watched');
    final data =
        await getCollection('/users/$userId/movies/watched', pageSize: 500);
    return (data as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(WatchedMovie.fromJson)
        .where((item) => item.removed != true)
        .toList();
  }

  static Future<WatchedMovie?> getLatestMovieWatched(
      String userId, int movieId) async {
    apiLogger.d('GET /users/$userId/movie/$movieId/watched');
    final data = await ApiClient.get('/users/$userId/movie/$movieId/watched');
    if (data == null) return null;
    if (data is! Map<String, dynamic>) return null;
    return WatchedMovie.fromJson(data);
  }

  static Future<FavoriteMovie> addToFavorites(
      String userId, int movieId) async {
    apiLogger.d('POST /users/$userId/movie/favorite/$movieId');
    final data = await ApiClient.post(
      '/users/$userId/movie/favorite/$movieId',
      body: {},
    );

    if (data == null) {
      throw Exception('API returned null response');
    }
    return FavoriteMovie.fromJson(data as Map<String, dynamic>);
  }

  /// Adds a group of movies to favourites through the backend's bulk route.
  /// The bulk route imports any missing TMDB movies before creating the user
  /// relationships, which is important for onboarding search results.
  static Future<void> addMoviesToFavorites(
      String userId, Iterable<int> movieIds) async {
    final ids = movieIds.toSet().toList(growable: false);
    if (ids.isEmpty) return;
    final saved = await ApiClient.post(
      '/users/$userId/movies/favorites',
      body: {'movieIds': ids},
    );
    _verifySavedFavourites(saved, ids, 'movieId');
  }

  /// Imports missing shows and adds favourites without duplicating existing ones.
  static Future<void> addShowsToFavorites(
      String userId, Iterable<int> showIds) async {
    final ids = showIds.toSet().toList(growable: false);
    if (ids.isEmpty) return;
    final saved = await ApiClient.post('/users/$userId/shows/favorites',
        body: {'showIds': ids});
    _verifySavedFavourites(saved, ids, 'showId');
  }

  static void _verifySavedFavourites(
      dynamic response, List<int> ids, String key) {
    final saved = response is List
        ? response
            .whereType<Map>()
            .where((row) => row['removed'] != true)
            .map((row) => row[key])
            .toSet()
        : <dynamic>{};
    if (!ids.every(saved.contains)) {
      throw StateError(
          'The server did not save all selected favourites. Please retry.');
    }
  }

  /// Adds a group of watched movies, importing missing TMDB movies first on
  /// the backend before watch entries are created.
  static Future<void> addMoviesToWatched(
      String userId, Iterable<int> movieIds) async {
    final ids = movieIds.toSet().toList(growable: false);
    if (ids.isEmpty) return;
    await ApiClient.post(
      '/users/$userId/movies/watched',
      body: {'movieIds': ids},
    );
  }

  static Future<void> removeFromFavorites(String userId, int movieId) async {
    apiLogger.d('DELETE /users/$userId/movie/favorite/$movieId');
    final data =
        await ApiClient.delete('/users/$userId/movie/favorite/$movieId');
    apiLogger.d('Response type: ${data.runtimeType}');
    // API returns the updated favorites list, not a single object
    // We don't need to parse it since we update locally in the UI
  }

  // ---- Reviews -------------------------------------------------------------

  static Future<void> deleteReview(Review review, String userId) async {
    final type = review.showId == null ? 'MOVIE' : 'SHOW';
    await ApiClient.delete('/users/$userId/reviews/$type/${review.id}');
  }

  static Future<List<Review>> getUserReviews(String userId) async {
    final data = await getCollection('/users/$userId/reviews', pageSize: 100);
    return (data as List<dynamic>)
        .map((item) => Review.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<List<Review>> getUserMovieReviews(String userId) async {
    apiLogger.d('GET /users/$userId/movies/reviews');
    final data =
        await getCollection('/users/$userId/movies/reviews', pageSize: 500);
    return (data as List<dynamic>)
        .map((e) => Review.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<Review> voteOnReview({
    required String mediaType,
    required String mediaId,
    required String reviewId,
    required String voteType,
  }) async {
    assert(voteType == 'upvote' || voteType == 'downvote');
    final data = await ApiClient.post(
      '/users/$mediaType/$mediaId/review/$reviewId/vote',
      body: {'voteType': voteType},
    );
    return Review.fromJson(data as Map<String, dynamic>);
  }

  /// Adds or removes an emoji reaction on a review.
  /// Pass [reactionType] as null to remove the current reaction.
  /// Returns the updated reactions map and the user's current reaction.
  static Future<({Map<String, int> reactions, String? myReaction})>
      reactToReview({
    required String mediaType,
    required String mediaId,
    required String reviewId,
    required String userId,
    required String? reactionType,
  }) async {
    final data = await ApiClient.post(
      '/users/$mediaType/$mediaId/review/$reviewId/react',
      body: {'userId': userId, 'reactionType': reactionType},
    ) as Map<String, dynamic>;
    final reactions = (data['reactions'] as Map<String, dynamic>?)
            ?.map((k, v) => MapEntry(k, (v as num).toInt())) ??
        {};
    return (reactions: reactions, myReaction: data['myReaction'] as String?);
  }

  static Future<Review> addMovieReview(Review review) async {
    apiLogger.d('POST /users/add/MOVIE/review');
    final data = await ApiClient.post(
      '/users/add/MOVIE/review',
      body: {
        'review': {
          'id': review.movieId,
          'userId': review.userId,
          if (review.watchEntryId != null) 'watchEntryId': review.watchEntryId,
          'mediaId': review.movieId,
          'title': review.title,
          'body': review.body,
          'rating': review.rating,
          'recommended': review.recommended,
          'language': review.language,
          'containsSpoilers': review.containsSpoilers,
          'upvotes': 0,
          'downvotes': 0,
        }
      },
    );
    if (review.movieId != null) {
      MovieRatingPrivacy.instance
          .ratingSaved(review.userId, review.movieId!, review.rating);
    }
    return Review.fromJson(data as Map<String, dynamic>);
  }

  static Future<Review> addShowReview(Review review) async {
    apiLogger.d('POST /users/add/SHOW/review');
    final data = await ApiClient.post(
      '/users/add/SHOW/review',
      body: {
        'review': {
          'id': review.showId,
          'userId': review.userId,
          'mediaId': review.showId,
          'title': review.title,
          'body': review.body,
          'rating': review.rating,
          'recommended': review.recommended,
          'language': review.language,
          'containsSpoilers': review.containsSpoilers,
          'upvotes': 0,
          'downvotes': 0,
        }
      },
    );
    return Review.fromJson(data as Map<String, dynamic>);
  }

  // ---- FCM Token Management ------------------------------------------------

  /// Saves (or updates) the FCM device token for push notifications.
  static Future<void> saveFcmToken(String userId, String token) async {
    await ApiClient.post(
      '/users/$userId/fcm-token',
      body: {'token': token},
    );
  }

  /// Removes the stored FCM device token (call on sign-out).
  static Future<void> removeFcmToken(String userId, String token) async {
    await ApiClient.delete(
      '/users/$userId/fcm-token',
      body: {'token': token},
    );
  }

  // ---- Ratings -------------------------------------------------------------

  static Future<List<MovieRating>> getUserMovieRatings(String userId) async {
    apiLogger.d('GET /users/$userId/movies/ratings');
    try {
      final data =
          await getCollection('/users/$userId/movies/ratings', pageSize: 500);
      final ratings = (data as List<dynamic>)
          .map((e) => MovieRating.fromJson(e as Map<String, dynamic>))
          .toList();
      apiLogger.i('[Ratings] Parsed ${ratings.length} ratings');
      return ratings;
    } catch (e) {
      apiLogger.e('[Ratings] Error fetching ratings: $e');
      rethrow;
    }
  }

  // ---- Watchlist -------------------------------------------------------------

  static Future<List<WatchlistMovie>> getUserWatchlist(String userId) async {
    try {
      final data = await getCollection('/users/$userId/watchlists',
          fields: watchlistFields);
      final rawWatchlist = data is Map<String, dynamic>
          ? data['movieWatchlistWithWatchedStatus'] ??
              data['movieWatchlist'] ??
              const <dynamic>[]
          : data;
      final watchlist = (rawWatchlist as List<dynamic>)
          .map((e) => WatchlistMovie.fromJson(e as Map<String, dynamic>))
          .toList();
      apiLogger.i('[Watchlist] Parsed ${watchlist.length} items');
      return watchlist;
    } catch (e) {
      apiLogger.e('[Watchlist] Error fetching watchlist: $e');
      rethrow;
    }
  }

  // ---- Mixed Lists (movies and shows) ---------------------------------------

  static Future<List<MovieList>> getMovieLists(String userId,
      {String? groupId}) async {
    final data = await _withMovieListsBasePath(
      userId,
      (basePath) => getCollection(basePath,
          pageSize: 100,
          queryParams: groupId == null ? null : {'groupId': groupId}),
    );
    final lists = (data as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(MovieList.fromJson)
        .where((list) => !list.removed)
        .toList()
      ..sort((a, b) => (a.createdAt ?? '').compareTo(b.createdAt ?? ''));
    return lists;
  }

  static Future<MovieList> createMovieList(
    String userId,
    CreateMovieListRequest request,
  ) async {
    final data = await _withMovieListsBasePath(
      userId,
      (basePath) => ApiClient.post(
        basePath,
        body: request.toJson(),
      ),
    );
    return MovieList.fromJson(data as Map<String, dynamic>);
  }

  static Future<MovieListEditReceipt> renameMovieList(
    String userId,
    String listId,
    UpdateMovieListRequest request,
  ) async {
    final data = await _withMovieListsBasePath(
      userId,
      (basePath) => ApiClient.patch(
        '$basePath/$listId',
        body: request.toJson(),
      ),
    );
    if (data is! Map || (data['id'] != null && data['id'] != listId)) {
      throw const FormatException('Invalid list edit response');
    }
    return data['sharingNotificationsHandled'] == true
        ? MovieListEditReceipt.complete
        : MovieListEditReceipt.legacy;
  }

  static Future<void> deleteMovieList(String userId, String listId) async {
    await _withMovieListsBasePath(
      userId,
      (basePath) => ApiClient.delete('$basePath/$listId'),
    );
  }

  static Future<MovieListMembership> getMovieListMembers(
    String userId,
    String listId,
  ) async {
    final data = await _withMovieListsBasePath(
      userId,
      (basePath) => ApiClient.get('$basePath/$listId/members'),
    );
    return MovieListMembership.fromJson(data as Map<String, dynamic>);
  }

  static Future<void> addMovieListMember(
    String userId,
    String listId,
    String collaboratorId,
  ) async {
    await _withMovieListsBasePath(
      userId,
      (basePath) => ApiClient.post(
        '$basePath/$listId/members',
        body: {'collaboratorId': collaboratorId},
      ),
    );
  }

  static Future<void> removeMovieListMember(
    String userId,
    String listId,
    String collaboratorId,
  ) async {
    await _withMovieListsBasePath(
      userId,
      (basePath) =>
          ApiClient.delete('$basePath/$listId/members/$collaboratorId'),
    );
  }

  static Future<List<MovieListMovie>> getMovieListMovies(
    String userId,
    String listId,
  ) async {
    final data = await _withMovieListsBasePath(
      userId,
      (basePath) => getCollection('$basePath/$listId/items',
          pageSize: 500,
          fields: const ['items', 'movies', 'shows'],
          queryParams: const {'compact': 'true'}),
    );
    final moviesList = data is Map<String, dynamic>
        ? data['items'] as List<dynamic>? ??
            data['movies'] as List<dynamic>? ??
            []
        : data as List<dynamic>? ?? [];
    final movies = moviesList
        .whereType<Map<String, dynamic>>()
        .map(MovieListMovie.fromJson)
        .where((entry) => !entry.removed)
        .toList()
      ..sort((a, b) => (b.createdAt ?? '').compareTo(a.createdAt ?? ''));
    return movies;
  }

  /// Older servers expose readable list contents separately from editor metadata.
  /// The existing contents endpoint remains authoritative; this grants no actions.
  static Future<MovieListMembership> getReadableMovieListSummary(
      String ownerId, String listId) async {
    final data = await _withMovieListsBasePath(
        ownerId, (basePath) => ApiClient.get('$basePath/$listId/items'));
    final summary = data is Map<String, dynamic> ? data['list'] : null;
    if (summary is! Map<String, dynamic> ||
        summary['id']?.toString() != listId ||
        !const ['PUBLIC', 'FRIENDS'].contains(summary['visibility'])) {
      throw const ApiException(statusCode: 404, message: 'List not available');
    }
    return MovieListMembership(
        id: listId,
        name: summary['name']?.toString() ?? 'List',
        ownerId: ownerId,
        scope: summary['scope']?.toString() ?? 'PERSONAL',
        visibility: summary['visibility'] as String);
  }

  static Future<MovieListMovie> addMovieToList(
    String userId,
    String listId,
    int movieId,
  ) async {
    final data = await _withMovieListsBasePath(
      userId,
      (basePath) => ApiClient.post(
        '$basePath/$listId/movies/$movieId',
        body: {},
      ),
    );
    final raw = data as Map<String, dynamic>;
    final movies = raw['movies'] as List<dynamic>? ??
        (raw['items'] as List<dynamic>? ?? const [])
            .where((item) =>
                item is Map<String, dynamic> && item['movieId'] != null)
            .toList(growable: false);
    final first = movies.whereType<Map<String, dynamic>>().firstOrNull;
    return MovieListMovie.fromJson(first ?? raw);
  }

  static Future<List<MovieListMovie>> addMoviesToList(
    String userId,
    String listId,
    List<int> movieIds,
  ) async {
    final data = await _withMovieListsBasePath(
      userId,
      (basePath) => ApiClient.post(
        '$basePath/$listId/items',
        body: {'movieIds': movieIds},
      ),
    );
    final raw = data as Map<String, dynamic>;
    final movies = raw['movies'] as List<dynamic>? ??
        (raw['items'] as List<dynamic>? ?? const [])
            .where((item) =>
                item is Map<String, dynamic> && item['movieId'] != null)
            .toList(growable: false);
    return movies
        .whereType<Map<String, dynamic>>()
        .map(MovieListMovie.fromJson)
        .toList(growable: false);
  }

  static Future<void> removeMovieFromList(
    String userId,
    String listId,
    int movieId,
  ) async {
    await _withMovieListsBasePath(
      userId,
      (basePath) => ApiClient.delete('$basePath/$listId/movies/$movieId'),
    );
  }

  static Future<List<MovieList>> getMyListsContainingMovie(
          String userId, int movieId,
          {List<MovieList>? lists}) =>
      getMyListsContainingMedia(userId, movieId, lists: lists);

  static Future<List<MovieList>> getMyListsContainingMedia(
    String userId,
    int mediaId, {
    List<MovieList>? lists,
    bool isShow = false,
  }) async {
    if (lists != null && lists.isEmpty) return const <MovieList>[];

    final data = await ApiClient.get(
        '/users/$userId/lists/containing/${isShow ? 'show' : 'movie'}/$mediaId',
        queryParams: lists == null ? const {'includePreviews': 'true'} : null);
    if (data is! Map<String, dynamic> ||
        data['listIds'] is! List ||
        (data['listIds'] as List).any((id) => id is! String)) {
      throw const FormatException('Invalid list membership response');
    }
    final ids = (data['listIds'] as List).cast<String>().toSet();
    if (ids.isEmpty) return const <MovieList>[];
    // Pickers keep their full metadata and permissions. Older servers return
    // only IDs, so detail pages still need the overview on those servers.
    if (lists == null && data.containsKey('lists')) {
      final previews = data['lists'];
      if (previews is! List) {
        throw const FormatException('Invalid list previews');
      }
      final matches = <String, MovieList>{};
      for (final row in previews) {
        if (row is! Map<String, dynamic> || !ids.contains(row['id'])) continue;
        final list = MovieList.fromJson(row);
        if (!list.removed) matches[list.id] = list;
      }
      if (matches.length != ids.length) {
        throw const FormatException('Incomplete list previews');
      }
      return matches.values.toList(growable: false);
    }
    final availableLists = lists ?? await getMovieLists(userId);
    return availableLists
        .where((list) => !list.removed && ids.contains(list.id))
        .toList(growable: false);
  }

  // ---- Show list compatibility over mixed lists -----------------------------

  static Future<List<ShowList>> getShowLists(String userId) async {
    final data = await _withMovieListsBasePath(
      userId,
      (basePath) => getCollection(basePath, pageSize: 100),
    );
    return (data as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(ShowList.fromJson)
        .where((list) => !list.removed)
        .toList()
      ..sort((a, b) => (a.createdAt ?? '').compareTo(b.createdAt ?? ''));
  }

  static Future<ShowList> createShowList(
    String userId,
    CreateShowListRequest request,
  ) async {
    final data = await _withMovieListsBasePath(
      userId,
      (basePath) => ApiClient.post(
        basePath,
        body: request.toJson(),
      ),
    );
    return ShowList.fromJson(data as Map<String, dynamic>);
  }

  static Future<ShowList> renameShowList(
    String userId,
    String listId,
    UpdateShowListRequest request,
  ) async {
    final data = await _withMovieListsBasePath(
      userId,
      (basePath) => ApiClient.patch(
        '$basePath/$listId',
        body: request.toJson(),
      ),
    );
    return ShowList.fromJson(data as Map<String, dynamic>);
  }

  static Future<void> deleteShowList(String userId, String listId) async {
    await _withMovieListsBasePath(
      userId,
      (basePath) => ApiClient.delete('$basePath/$listId'),
    );
  }

  static Future<List<TvShow>> getShowListShows(
    String userId,
    String listId,
  ) async {
    final data = await _withMovieListsBasePath(
      userId,
      (basePath) => getCollection('$basePath/$listId/items',
          pageSize: 500,
          fields: const ['items', 'movies', 'shows'],
          queryParams: const {'compact': 'true'}),
    );
    final source = data is Map<String, dynamic>
        ? data['shows'] as List<dynamic>? ??
            (data['items'] as List<dynamic>? ?? const [])
                .where((item) =>
                    item is Map<String, dynamic> && item['showId'] != null)
                .toList(growable: false)
        : data as List<dynamic>? ?? const [];
    return source.whereType<Map<String, dynamic>>().map((json) {
      final showJson = json['show'] is Map<String, dynamic>
          ? json['show'] as Map<String, dynamic>
          : json;
      return TvShow.fromJson(showJson);
    }).toList(growable: false);
  }

  static Future<void> addShowToList(
    String userId,
    String listId,
    int showId,
  ) async {
    await _withMovieListsBasePath(
      userId,
      (basePath) => ApiClient.post(
        '$basePath/$listId/shows/$showId',
        body: {},
      ),
    );
  }

  static Future<void> addShowsToList(
    String userId,
    String listId,
    List<int> showIds,
  ) async {
    await _withMovieListsBasePath(
      userId,
      (basePath) => ApiClient.post(
        '$basePath/$listId/items',
        body: {'showIds': showIds},
      ),
    );
  }

  static Future<void> removeShowFromList(
    String userId,
    String listId,
    int showId,
  ) async {
    await _withMovieListsBasePath(
      userId,
      (basePath) => ApiClient.delete('$basePath/$listId/shows/$showId'),
    );
  }

  static Future<List<MovieFriendListEntry>> getFriendsListsContainingMovie(
    String userId,
    int movieId,
  ) async {
    final rows = await movieFriendRows(movieId, userId);
    return rows.items
        .where((entry) => entry['list'] != null || entry['id'] != null)
        .map(MovieFriendListEntry.fromJson)
        .where(
            (entry) => entry.listId.isNotEmpty && entry.friendUserId.isNotEmpty)
        .toList(growable: false);
  }

  // ---- Rewatch / watch entries ----------------------------------------------

  // A post-save read must never join the detail page's pre-save GET.
  static int _historyRevision = 0;

  static Future<MovieWatchEntry> logMovieWatch(
    String userId,
    LogMovieWatchRequest request,
  ) async {
    final data = await ApiClient.post(
      request.draftId == null
          ? '/users/$userId/movie/watches'
          : '/watch-requests/log-watch',
      body: {
        ...request.toJson(),
        if (request.draftId != null) 'userId': userId
      },
    );
    _historyRevision++;
    final entry = MovieWatchEntry.fromJson(data as Map<String, dynamic>);
    MovieRatingPrivacy.instance
        .ratingSaved(userId, entry.movieId, entry.rating);
    return entry;
  }

  static Future<List<MovieWatchEntry>> getUserMovieWatches(
      String userId) async {
    final data =
        await getCollection('/users/$userId/movie/watches', pageSize: 200);
    final watches = (data as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(MovieWatchEntry.fromJson)
        .where((entry) => !entry.removed)
        .toList()
      ..sort((a, b) => (b.watchedAt ?? '').compareTo(a.watchedAt ?? ''));
    return watches;
  }

  static Future<DiaryRead> getDiaryWeekPreview(
      String userId, DateTime monday) async {
    // Construct local midnights independently to handle daylight saving.
    final nextMonday = DateTime(monday.year, monday.month, monday.day + 7);
    final uri = Uri(path: '/users/$userId/movie/watches', queryParameters: {
      'preview': 'week',
      'start': monday.toUtc().toIso8601String(),
      'end': nextMonday.toUtc().toIso8601String(),
    });
    final dynamic data;
    try {
      data = await ApiClient.get(uri.toString());
    } on ApiException catch (error) {
      // Older APIs reject unknown preview values. Never downgrade a denied
      // request or retry a transient outage with a larger read.
      if (error.statusCode != 400) rethrow;
      return (
        entries: await getUserMovieWatches(userId),
        rewatches: <String>{},
        complete: true,
      );
    }
    final entries = <MovieWatchEntry>[];
    final rewatches = <String>{};
    for (final row in (data as List).whereType<Map<String, dynamic>>()) {
      if (row['userId'] != userId || row['removed'] == true) continue;
      final entry = MovieWatchEntry.fromJson(row);
      entries.add(entry);
      if (row['rewatch'] == true) rewatches.add(entry.id);
    }
    return (entries: entries, rewatches: rewatches, complete: false);
  }

  static Future<MovieWatchEntry?> getLatestDiaryEntry(String userId) async {
    final data =
        await ApiClient.get('/users/$userId/movie/watches?preview=latest');
    // Older compatible APIs can ignore the optional preview. Select safely
    // from that response too, without inventing a viewing date for an import.
    final entries = (data as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(MovieWatchEntry.fromJson)
        .where((entry) => entry.userId == userId && !entry.removed)
        .toList()
      ..sort((a, b) {
        final order = (b.createdAt ?? '').compareTo(a.createdAt ?? '');
        return order == 0 ? b.id.compareTo(a.id) : order;
      });
    return entries.firstOrNull;
  }

  static Future<List<MovieWatchEntry>> getMovieWatchHistory(
    String userId,
    int movieId,
  ) async {
    final data = await getCollection('/users/$userId/movie/$movieId/watches',
        pageSize: 200, requestScope: 'history:$_historyRevision');
    final watches = (data as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(MovieWatchEntry.fromJson)
        .where((entry) => !entry.removed)
        .toList()
      ..sort((a, b) => (b.watchedAt ?? '').compareTo(a.watchedAt ?? ''));
    return watches;
  }

  static Future<MovieWatchEntry> updateMovieWatch(
    String userId,
    String watchEntryId,
    UpdateMovieWatchRequest request,
  ) async {
    final data = request.draftId != null
        ? await ApiClient.post('/watch-requests/log-watch', body: {
            ...request.toJson(),
            'userId': userId,
            'watchEntryId': watchEntryId
          })
        : await ApiClient.patch('/users/$userId/movie/watches/$watchEntryId',
            body: request.toJson());
    _historyRevision++;
    final entry = MovieWatchEntry.fromJson(data as Map<String, dynamic>);
    MovieRatingPrivacy.instance
        .ratingSaved(userId, entry.movieId, entry.rating);
    return entry;
  }

  static Future<void> deleteMovieWatch(
      String userId, String watchEntryId) async {
    await ApiClient.delete('/users/$userId/movie/watches/$watchEntryId');
    _historyRevision++;
  }

  static Future<ShowWatchEntry> logShowWatch(
    String userId,
    LogShowWatchRequest request,
  ) async {
    final data = await ApiClient.post(
      '/users/$userId/show/watches',
      body: request.toJson(),
    );
    return ShowWatchEntry.fromJson(data as Map<String, dynamic>);
  }

  static Future<List<ShowWatchEntry>> getUserShowWatches(String userId) async {
    final data = await ApiClient.get('/users/$userId/show/watches');
    final watches = (data as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(ShowWatchEntry.fromJson)
        .where((entry) => !entry.removed)
        .toList()
      ..sort((a, b) => (b.watchedAt ?? '').compareTo(a.watchedAt ?? ''));
    return watches;
  }

  static Future<List<ShowWatchEntry>> getShowWatchHistory(
    String userId,
    int showId,
  ) async {
    final data = await ApiClient.get('/users/$userId/show/$showId/watches');
    final watches = (data as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(ShowWatchEntry.fromJson)
        .where((entry) => !entry.removed)
        .toList()
      ..sort((a, b) => (b.watchedAt ?? '').compareTo(a.watchedAt ?? ''));
    return watches;
  }

  static Future<ShowWatchEntry> updateShowWatch(
    String userId,
    String watchEntryId,
    UpdateShowWatchRequest request,
  ) async {
    final data = await ApiClient.patch(
      '/users/$userId/show/watches/$watchEntryId',
      body: request.toJson(),
    );
    return ShowWatchEntry.fromJson(data as Map<String, dynamic>);
  }

  static Future<void> deleteShowWatch(
      String userId, String watchEntryId) async {
    await ApiClient.delete('/users/$userId/show/watches/$watchEntryId');
  }

  // ---- Wrapped / Year in Review ---------------------------------------------

  static Future<MovieWrapped> getMovieWrapped(String userId, int year) async {
    final data = await ApiClient.get('/users/$userId/movie/wrapped/$year');
    return MovieWrapped.fromJson(data as Map<String, dynamic>);
  }

  // Only the current viewer's selection is reusable. Keep names as well as
  // IDs so a provider with a replacement TMDB ID still matches by name.
  static ({
    String viewer,
    int token,
    DateTime until,
    List<WatchProvider> rows
  })? _viewerProviders;
  static int _providerRevision = 0;

  static void clearViewerProviders() {
    _providerRevision++;
    _viewerProviders = null;
  }

  static Future<List<WatchProvider>> getViewerWatchProviders(String viewer,
      {bool refresh = false}) async {
    final token = ApiClient.tokenRevision;
    final cached = _viewerProviders;
    if (!refresh &&
        cached != null &&
        cached.viewer == viewer &&
        cached.token == token &&
        DateTime.now().isBefore(cached.until)) {
      return cached.rows;
    }
    final revision = _providerRevision;
    final rows =
        List<WatchProvider>.unmodifiable(await getUserWatchProviders(viewer));
    if (token == ApiClient.tokenRevision && revision == _providerRevision) {
      _viewerProviders = (
        viewer: viewer,
        token: token,
        until: DateTime.now().add(const Duration(minutes: 2)),
        rows: rows
      );
    }
    return rows;
  }

  static Future<List<WatchProvider>> getUserWatchProviders(
      String userId) async {
    final data = await ApiClient.get('/users/$userId/watch-providers',
        requestScope: 'providers:$_providerRevision');

    final list = data['watchProviders'] as List<dynamic>;

    return list
        .map((item) => WatchProvider.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<void> updateUserWatchProviders(
    String userId,
    List<int> watchProviderIds,
  ) async {
    await ApiClient.put(
      '/users/$userId/watch-providers',
      body: {
        'watchProviderIds': watchProviderIds,
      },
    );
    clearViewerProviders();
  }
}
