import 'dart:async';

import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/notification.dart';

import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/data/show_service.dart';
import 'package:flixie_app/features/watchlist/data/watchlist_batches.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';
import 'package:flixie_app/features/profile/data/notification_service.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/core/utils/notification_visibility.dart';
import 'package:flixie_app/features/social/presentation/controllers/friend_actions_controller.dart';
import 'package:flixie_app/features/profile/presentation/controllers/profile_lookup_controller.dart';
import 'package:flixie_app/core/auth/auth_prefetch_snapshot.dart';

class AuthPrefetchCoordinator {
  AuthPrefetchCoordinator({
    required MovieService movieService,
    FriendActionsController? friendActionsController,
    ProfileLookupController? profileLookupController,
  });

  Future<AuthPrefetchSnapshot> prefetch(
    String userId, {
    String region = 'GB',
    Iterable<int> watchlistMovieIds = const [],
    bool includeNotifications = true,
  }) async {
    // Watchlist and favourites are already in the authenticated User snapshot.
    // Warm only the notification inbox here. Home owns its own sections; history,
    // reviews, ratings and streaming availability load at their point of use.
    if (!includeNotifications) return const AuthPrefetchSnapshot();
    final page = await NotificationService.getPage(userId);
    final notifications = page.items;
    final visible = visibleNotificationsForUser(notifications, userId);
    return AuthPrefetchSnapshot(
      notifications: visible,
      notificationETag: page.etag,
      unreadNotificationCount: page.unreadCount,
    );
  }

  Future<
      ({
        Map<int, List<WatchProvider>> providersByMovieId,
        Map<int, List<WatchProvider>> providersByShowId,
        Set<int> userProviderIds,
      })> fetchWatchProviders(
    String userId,
    Iterable<int> movieIds, {
    required String region,
    Iterable<int> showIds = const [],
    bool Function()? isCurrent,
    void Function(Map<int, List<WatchProvider>>, Set<int>)? onProgress,
  }) async {
    final userProviders = await UserService.getViewerWatchProviders(userId);
    final userProviderIds =
        userProviders.map((provider) => provider.id).toSet();
    final movies = <int, List<WatchProvider>>{};
    final shows = <int, List<WatchProvider>>{};
    final cache = MovieCacheService();
    final revision = cache.revision;
    final missing = <ProviderTitle>[];
    for (final id in movieIds.toSet()) {
      final offers = cache.getWatchProviders(id, region);
      if (offers == null) {
        missing.add((mediaType: 'movie', id: id));
      } else {
        movies[id] = offers;
      }
    }
    for (final id in showIds.toSet()) {
      final offers = ShowService.cachedShowWatchProviders(id, region);
      if (offers == null) {
        missing.add((mediaType: 'show', id: id));
      } else {
        shows[id] = offers;
      }
    }
    bool current() => isCurrent?.call() ?? true;
    if (current()) onProgress?.call(Map.of(movies), userProviderIds);
    for (var start = 0; start < missing.length; start += watchlistBatchSize) {
      if (!current()) break;
      final page = missing.skip(start).take(watchlistBatchSize).toList();
      try {
        final results = await readProviderBatch(region, page);
        if (!current()) break;
        final added = <int, List<WatchProvider>>{};
        for (final entry in results.entries) {
          final id = entry.key.id;
          if (entry.key.mediaType == 'show') {
            shows[id] = entry.value;
            ShowService.cacheShowWatchProviders(id, region, entry.value);
          } else {
            added[id] = entry.value;
            if (cache.revision == revision) {
              cache.cacheWatchProviders(id, region, entry.value);
            }
          }
        }
        movies.addAll(added);
        onProgress?.call(added, userProviderIds);
      } on ApiException catch (error) {
        if (error.statusCode == 401 || error.statusCode == 403) rethrow;
        // Leave a failed page unknown and continue independent pages.
      } on FormatException {
        // A malformed or wrong-region page is not a confirmed empty result.
      }
    }
    return (
      providersByMovieId: movies,
      providersByShowId: shows,
      userProviderIds: userProviderIds
    );
  }

  Future<NotificationPage?> fetchNotificationPage(String userId,
          {String? ifNoneMatch}) =>
      NotificationService.checkPage(userId, ifNoneMatch: ifNoneMatch);

  Future<List<FlixieNotification>?> fetchNotifications(String userId) async {
    try {
      return await NotificationService.getNotifications(userId);
    } catch (error) {
      logger.w('[AuthPrefetchCoordinator] inbox refresh failed: $error');
      return null;
    }
  }

  Future<int?> fetchUnreadCount(String userId) async {
    try {
      return (await NotificationService.getPage(userId)).unreadCount;
    } catch (e) {
      logger
          .w('[AuthPrefetchCoordinator] notification count refresh error: $e');
      return null;
    }
  }
}
