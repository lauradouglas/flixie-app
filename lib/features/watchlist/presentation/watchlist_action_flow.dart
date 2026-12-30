import 'package:flixie_app/features/movies/presentation/rewatch_reflection_flow.dart';
import 'package:flixie_app/features/movies/presentation/watch_log_feedback.dart';
import 'watchlist_save_feedback.dart';
import 'controllers/watch_soon_controller.dart';
import 'package:flixie_app/l10n/localization.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_entry_review_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/external_watch_invite_sheet.dart';
import 'package:flixie_app/features/movies/models/external_watch_invite.dart';
import 'package:uuid/uuid.dart';
import 'package:flixie_app/features/movies/models/watch_log_details.dart';
import 'package:flixie_app/features/social/data/friend_service.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/core/utils/favourite_limits.dart';
import '../data/watchlist_batches.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/features/movies/presentation/widgets/add_to_list_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_log_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_request_sheet.dart';
import 'package:flixie_app/features/profile/presentation/widgets/favourite_limit_sheet.dart';
import 'package:flixie_app/models/favorite_movie.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/watched_movie.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

import '../data/watchlist_data_service.dart';
import '../models/watchlist_show_entry.dart';
import 'controllers/watchlist_controller.dart';
import 'widgets/watchlist_movie_search_sheet.dart';

/// Presents Watchlist action sheets, analytics and success/error feedback.
/// Persisted changes go through the data service; list state stays in the controller.
class WatchlistActionFlow {
  WatchlistActionFlow(
      {required this.context,
      required WatchlistController watchlist,
      WatchlistDataService? service})
      : _watchlist = watchlist,
        _service = service ?? const WatchlistDataService();

  final BuildContext context;
  final WatchlistController _watchlist;
  final WatchlistDataService _service;

  Future<void> addMovie() async {
    final authProvider = context.read<AuthProvider>();
    final analytics = context.read<AnalyticsController>();
    final user = authProvider.dbUser;
    if (user == null) return;

    final existingMovieIds =
        _watchlist.allWatchlist.map((item) => item.movieId).toSet();
    final selected = await showModalBottomSheet<MovieShort>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .9),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AccountPromptGuard(
          owner: user.id,
          child: WatchlistMovieSearchSheet(
            existingMovieIds: existingMovieIds,
            existingShowIds:
                _watchlist.allShowWatchlist.map((e) => e.showId).toSet(),
            service: _service,
          )),
    );
    if (!context.mounted ||
        selected == null ||
        authProvider.dbUser?.id != user.id) {
      return;
    }

    if (_watchlist.isSaved(selected.isShow, selected.id)) {
      ScaffoldMessenger.of(context).showFlixieToast(
        FlixieToast(
            type: FlixieToastType.info,
            content: Text('${selected.name} is already in your watchlist')),
      );
      return;
    }

    try {
      if (selected.isShow) {
        await _service.addShowToWatchlist(user.id, selected.id);
        if (!context.mounted || authProvider.dbUser?.id != user.id) return;
        final entries =
            List<dynamic>.of(_watchlist.user?.showWatchlist ?? const [])
              ..removeWhere((entry) =>
                  entry is Map && watchlistInt(entry['showId']) == selected.id);
        authProvider.updateUserList(showWatchlist: [
          {
            'showId': selected.id,
            'removed': false,
            'createdAt': DateTime.now().toUtc().toIso8601String(),
            'show': {
              'id': selected.id,
              'name': selected.name,
              'posterPath': selected.poster,
              'firstAirDate': selected.releaseDate,
              'voteAverage': selected.voteAverage,
              'episodeRuntime': selected.runtime
            }
          },
          ...entries,
        ]);
        authProvider.markChanged(ActivityArea.watchlist);
        unawaited(analytics
            .watchlistAdded(
                contentType: 'show',
                contentId: selected.id,
                source: 'watchlist')
            .catchError((Object error) {
          logger.w('Watchlist saved; analytics unavailable.', error: error);
        }));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
              type: FlixieToastType.success,
              content: Text('${selected.name} saved to Watchlist')));
        }
        return;
      }
      final addedResponse = await _service.addToWatchlist(user.id, selected.id);
      if (!context.mounted || authProvider.dbUser?.id != user.id) {
        return;
      }
      unawaited(analytics
          .watchlistAdded(
        contentType: 'movie',
        contentId: selected.id,
        source: 'watchlist',
      )
          .catchError((Object error) {
        logger.w('Watchlist saved; analytics unavailable.', error: error);
      }));
      final added = _entryWithMovieFallback(addedResponse, selected);
      final currentWatchlist =
          List<WatchlistMovie>.from(_watchlist.allWatchlist);
      currentWatchlist.removeWhere((item) => item.movieId == selected.id);
      currentWatchlist.add(added);

      authProvider.updateUserList(movieWatchlist: currentWatchlist);
      authProvider.markChanged(ActivityArea.watchlist);
      _watchlist.addMovie(added);

      if (context.mounted) {
        await showWatchlistSaveFeedback(context,
            owner: user.id,
            movie: added.movie!,
            isCurrent: () => authProvider.dbUser?.id == user.id);
      }
    } catch (e) {
      debugPrint('Error adding title to watchlist: $e');
      if (!context.mounted || authProvider.dbUser?.id != user.id) return;
      ScaffoldMessenger.of(context).showFlixieToast(
        FlixieToast(
          type: FlixieToastType.error,
          content: const Text('Failed to add title to watchlist'),
          backgroundColor: context.colors.danger,
        ),
      );
    }
  }

  Future<({MovieWatchEntry entry, bool allowGuidance})?> _confirmWatchEntry(
    WatchlistMovie item,
    String userId,
  ) async {
    var didSubmit = false;
    var reflectionShown = false;
    final analytics = context.read<AnalyticsController>();
    final draftId = const Uuid().v4();
    var details = const WatchLogDetails();
    ExternalWatchInvite? invite;
    var writeReview = false;
    MovieWatchEntry? reviewWatch;
    await showMovieWatchLogSheet<void>(
      movieId: item.movieId,
      movieTitle: item.movie?.title,
      releaseDate: item.movie?.releaseDate,
      context: context,
      builder: (_) => RewatchLogSheet(
        movieTitle: item.movie?.title,
        showReviewOption: true,
        onReviewSelected: (value) => writeReview = value,
        loadFriends: () async =>
            (await FriendService.getFriends(userId)).friendships,
        onDetailsChanged: (value) => details = value,
        onSubmit: ({
          required String? watchedAt,
          required double? rating,
          required bool? recommended,
          required String? notes,
        }) async {
          if (!context.mounted ||
              context.read<AuthProvider>().dbUser?.id != userId) {
            throw StateError('Your session has changed. Reopen the watch log.');
          }
          final savedWatch = await _service.logMovieWatch(
            userId,
            LogMovieWatchRequest(
              watchedAtCinema: details.watchedAtCinema,
              draftId: draftId,
              companionId: details.companion?.id,
              companionIds:
                  details.companions.map((friend) => friend.id).toList(),
              externalCompanionName: details.externalCompanionName,
              movieId: item.movieId,
              watchedAt: watchedAt,
              rating: rating,
              recommended: recommended,
              notes: notes,
            ),
          );
          reviewWatch = savedWatch;
          if (context.mounted &&
              context.read<AuthProvider>().dbUser?.id == userId) {
            context.read<WatchSoonController?>()?.watchLogged(item.movieId);
          }
          invite = savedWatch.externalInvite;
          didSubmit = true;
          if (context.mounted &&
              context.read<AuthProvider>().dbUser?.id == userId) {
            unawaited(() async {
              final date = _watchlist.newlyAvailableOnly
                  ? _watchlist.availabilityDate
                  : null;
              if (date != null) {
                await analytics.availabilityDigestMovieOpened(
                    item.movieId, date,
                    recordOpen: false);
              }
              if (!context.mounted ||
                  context.read<AuthProvider>().dbUser?.id != userId) {
                return;
              }
              await analytics.watchLogged(
                  contentType: 'movie',
                  contentId: item.movieId,
                  source: 'watchlist',
                  recommended: recommended);
            }()
                .catchError((Object _) {}));
          }
          if (rating != null) {
            // Analytics must not turn a committed save into a failed draft.
            unawaited(
                analytics.ratingSaved(source: 'watchlist').catchError((_) {}));
          }
          if (context.mounted) {
            context.read<AuthProvider>().markWatchLogged(libraryUpdated: false);
          }
        },
      ),
    );
    if (didSubmit && writeReview && context.mounted) {
      await showWatchEntryReviewSheet(context,
          userId: userId,
          movieId: item.movieId,
          mediaTitle: item.movie?.title,
          mediaPoster: item.movie?.posterPath,
          watchedAt: reviewWatch?.watchedAt,
          watchEntryId: reviewWatch?.id,
          rating: reviewWatch?.rating,
          recommended: reviewWatch?.recommended);
    }
    if (didSubmit && reviewWatch != null && context.mounted) {
      reflectionShown = await offerRewatchReflection(context,
          userId: userId, saved: reviewWatch!, movieTitle: item.movie?.title);
    }
    if (context.mounted &&
        context.read<AuthProvider>().dbUser?.id == userId &&
        invite?.available == true) {
      await showExternalWatchInviteSheet(
          context, invite!, item.movie?.title ?? 'this film');
    }
    if (!context.mounted ||
        context.read<AuthProvider>().dbUser?.id != userId ||
        !didSubmit ||
        reviewWatch == null) {
      return null;
    }
    return (
      entry: reviewWatch!,
      allowGuidance:
          !writeReview && !reflectionShown && invite?.available != true
    );
  }

  WatchlistMovie _entryWithMovieFallback(
    WatchlistMovie entry,
    MovieShort movie,
  ) {
    if (entry.movie != null) return entry;
    return WatchlistMovie(
      id: entry.id,
      userId: entry.userId,
      movieId: entry.movieId,
      removed: entry.removed,
      createdAt: entry.createdAt,
      updatedAt: entry.updatedAt,
      movie: WatchlistMovieDetails(
        id: movie.id,
        title: movie.name,
        posterPath: movie.poster,
        releaseDate: movie.releaseDate,
        voteAverage: movie.voteAverage,
      ),
    );
  }

  Future<void> markAsWatched(WatchlistMovie item) async {
    final authProvider = context.read<AuthProvider>();
    final analytics = context.read<AnalyticsController>();
    final user = authProvider.dbUser;
    if (user == null) return;
    final committed = await _confirmWatchEntry(item, user.id);
    if (committed == null ||
        !context.mounted ||
        authProvider.dbUser?.id != user.id) {
      return;
    }

    try {
      // The submitted watch entry marks the movie as watched. Only now remove
      // it from the watchlist and update local state.
      await _service.removeFromWatchlist(user.id, item.movieId);
      if (!context.mounted || authProvider.dbUser?.id != user.id) {
        return;
      }
      await analytics.watchlistItemRemoved(source: 'watchlist');
      await analytics.movieRemovedFromWatchlist();
      final watchedMovie = await _service.addToWatched(user.id, item.movieId);
      if (!context.mounted || authProvider.dbUser?.id != user.id) {
        return;
      }

      // Update the local user lists
      final currentWatchlist =
          List<WatchlistMovie>.from(_watchlist.allWatchlist);
      currentWatchlist.removeWhere((w) => w.movieId == item.movieId);

      final currentWatched = authProvider.dbUser?.watchedMovies == null
          ? null
          : List<WatchedMovie>.from(authProvider.dbUser!.watchedMovies!);
      // Add the watched movie (prefer the API response, fallback to minimal object)
      currentWatched?.add(watchedMovie ??
          WatchedMovie(
            id: '',
            userId: user.id,
            movieId: item.movieId,
            watchedAt: committed.entry.watchedAt,
          ));

      // Update provider with both lists
      authProvider.updateUserList(
        movieWatchlist: currentWatchlist,
        watchedMovies: currentWatched,
      );
      authProvider.markWatchLogged(libraryUpdated: true);

      // Update local state
      _watchlist.removeMovies({item.movieId});

      if (context.mounted) {
        await showWatchLogFeedback(context,
            entry: committed.entry,
            title: item.movie?.title,
            posterPath: item.movie?.posterPath,
            isCurrent: () => authProvider.dbUser?.id == user.id,
            allowGuidance: committed.allowGuidance);
      }
    } catch (e) {
      debugPrint('Error marking as watched: $e');
      if (context.mounted && authProvider.dbUser?.id == user.id) {
        ScaffoldMessenger.of(context).showFlixieToast(
          FlixieToast(
            type: FlixieToastType.error,
            content: const Text(
                'Watch saved. Couldn’t update Watchlist. Pull down to refresh.'),
            backgroundColor: context.colors.danger,
          ),
        );
      }
    }
  }

  Future<void> removeMovie(WatchlistMovie item) async {
    final authProvider = context.read<AuthProvider>();
    final analytics = context.read<AnalyticsController>();
    final user = authProvider.dbUser;
    if (user == null) return;

    // Check if already in watched list before removing
    final alreadyWatched =
        _watchlist.user?.isMovieWatched(item.movieId) == true;

    try {
      await _service.removeFromWatchlist(user.id, item.movieId);
      await analytics.watchlistItemRemoved(source: 'watchlist');
      await analytics.movieRemovedFromWatchlist();
      if (!context.mounted || authProvider.dbUser?.id != user.id) return;

      // Update the local user list
      final currentWatchlist =
          List<WatchlistMovie>.from(_watchlist.allWatchlist);
      currentWatchlist.removeWhere((w) => w.movieId == item.movieId);

      // Update provider
      authProvider.updateUserList(movieWatchlist: currentWatchlist);
      authProvider.markChanged(ActivityArea.watchlist);

      _watchlist.removeMovies({item.movieId});

      if (context.mounted) {
        ScaffoldMessenger.of(context).showFlixieToast(
          FlixieToast(
            type: FlixieToastType.success,
            content:
                Text('${item.movie?.title ?? "Film"} removed from watchlist'),
          ),
        );
      }

      // If not already in watched list, offer to add it
      if (!alreadyWatched && context.mounted) {
        final markWatched = await showFlixiePromptSheet<bool>(
          context: context,
          builder: (ctx) => FlixiePromptSheetContent(
            title: Text('Did you watch it?',
                style: TextStyle(color: context.colors.light)),
            content: Text(
                'Want to add ${item.movie?.title ?? "this film"} to your watched list?',
                style: TextStyle(color: context.colors.medium)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child:
                    Text('No', style: TextStyle(color: context.colors.medium)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Yes!',
                    style: TextStyle(color: FlixieColors.primary)),
              ),
            ],
          ),
        );
        if (markWatched == true && context.mounted) {
          final committed = await _confirmWatchEntry(item, user.id);
          if (committed == null ||
              !context.mounted ||
              authProvider.dbUser?.id != user.id) {
            return;
          }
          final watchedResult =
              await _service.addToWatched(user.id, item.movieId);
          if (!context.mounted || authProvider.dbUser?.id != user.id) {
            return;
          }
          final currentWatched = authProvider.dbUser?.watchedMovies == null
              ? null
              : List<WatchedMovie>.from(authProvider.dbUser!.watchedMovies!);
          currentWatched?.add(watchedResult ??
              WatchedMovie(
                id: '',
                userId: user.id,
                movieId: item.movieId,
                watchedAt: committed.entry.watchedAt,
              ));
          if (currentWatched != null) {
            authProvider.updateUserList(watchedMovies: currentWatched);
          }
          authProvider.markChanged(ActivityArea.diary,
              {ActivityArea.recommendations, ActivityArea.challenges});
          if (context.mounted) {
            await showWatchLogFeedback(context,
                entry: committed.entry,
                title: item.movie?.title,
                posterPath: item.movie?.posterPath,
                isCurrent: () => authProvider.dbUser?.id == user.id,
                allowGuidance: committed.allowGuidance);
          }
        }
      }
    } catch (e) {
      debugPrint('Error removing from watchlist: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showFlixieToast(
          FlixieToast(
            type: FlixieToastType.error,
            content: const Text('Failed to remove from watchlist'),
            backgroundColor: context.colors.danger,
          ),
        );
      }
    }
  }

  Future<void> clearWatchedMovies() async {
    final authProvider = context.read<AuthProvider>();
    final analytics = context.read<AnalyticsController>();
    final user = authProvider.dbUser;
    if (user == null) return;
    final watchedIds =
        _watchlist.user?.watchedMovies?.map((item) => item.movieId).toSet() ??
            <int>{};
    final watchedItems = _watchlist.allWatchlist
        .where((item) => watchedIds.contains(item.movieId))
        .toList();
    if (watchedItems.isEmpty) return;

    final confirmed = await showFlixiePromptSheet<bool>(
          context: context,
          builder: (dialogContext) => FlixiePromptSheetContent(
            title: const Text('Clear watched films?'),
            content: Text(
              'Remove ${watchedItems.length} watched ${watchedItems.length == 1 ? 'film' : 'films'} from your watchlist? Your watch history will not be affected.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.colors.danger,
                ),
                child: const Text('Clear watched'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !context.mounted || authProvider.dbUser?.id != user.id) {
      return;
    }

    bool current() => context.mounted && authProvider.dbUser?.id == user.id;
    final removed = <int>{};
    final skipped = <int>{};
    final ids = watchedItems.map((item) => item.movieId).toSet().toList();
    // Only send IDs that were confirmed. Never fall back to unconditional
    // deletes if a film is no longer watched or the response is uncertain.
    for (var start = 0; start < ids.length; start += watchlistBatchSize) {
      if (!current()) return;
      final page = ids.skip(start).take(watchlistBatchSize).toList();
      try {
        final receipt = await _service.clearWatched(page);
        removed.addAll(receipt.removed);
        skipped.addAll(receipt.skipped);
      } on ApiException catch (error) {
        if (error.statusCode == 401 || error.statusCode == 403) break;
      } on Exception {
        // Unconfirmed pages are reconciled with the viewer's saved titles.
      }
    }
    if (!current()) return;
    if (removed.isNotEmpty) {
      final updated = _watchlist.allWatchlist
          .where((item) => !removed.contains(item.movieId))
          .toList();
      authProvider.updateUserList(movieWatchlist: updated);
      authProvider.markChanged(ActivityArea.watchlist);
      if (!current()) return;
      _watchlist.removeMovies(removed);
      unawaited(analytics.watchlistItemRemoved(source: 'watchlist'));
      unawaited(analytics.movieRemovedFromWatchlist());
    }
    if (!context.mounted) return;
    final failed = ids.length - removed.length - skipped.length;
    final String message;
    if (failed > 0 || skipped.isNotEmpty) {
      // A skipped ID may still be saved, or a prior attempt may have succeeded
      // without delivering a receipt. Refresh membership once, never the diary.
      unawaited(_watchlist.refreshWatchlist());
      message = [
        'Removed ${removed.length}.',
        if (skipped.isNotEmpty) 'Skipped ${skipped.length}.',
        if (failed > 0) 'Couldn’t remove $failed. Try again.',
      ].join(' ');
    } else {
      message =
          "${removed.length} watched ${removed.length == 1 ? 'film' : 'films'} removed from your watchlist";
    }
    ScaffoldMessenger.of(context).showFlixieToast(
      FlixieToast(
        type: failed == 0 ? FlixieToastType.success : FlixieToastType.error,
        content: Text(message),
        backgroundColor: failed == 0
            ? context.colors.surfaceElevated
            : context.colors.danger,
      ),
    );
  }

  Future<void> addToFavourites(WatchlistMovie item) async {
    final authProvider = context.read<AuthProvider>();
    final analytics = context.read<AnalyticsController>();
    final owner = authProvider.dbUser?.id;
    if (owner == null) return;
    if (authProvider.dbUser?.favoriteMovies == null) {
      try {
        final movies = await _service.movieFavourites(owner);
        if (!context.mounted || authProvider.dbUser?.id != owner) return;
        if (authProvider.dbUser!.favoriteMovies == null) {
          authProvider.updateUserList(favoriteMovies: movies);
        }
      } catch (_) {
        if (!context.mounted || authProvider.dbUser?.id != owner) return;
        ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
            type: FlixieToastType.error,
            content: const Text('Couldn’t load favourites. Try again.')));
        return;
      }
    }
    final user = authProvider.dbUser;
    if (user == null) return;

    final movieId = item.movieId;
    if (user.isMovieFavorite(movieId)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showFlixieToast(
          FlixieToast(
            type: FlixieToastType.info,
            content: Text(
              context.l10n.isAlreadyInFavourites(
                  (item.movie?.title ?? "Film").toString()),
            ),
          ),
        );
      }
      return;
    }

    final activeFavouriteCount =
        (user.favoriteMovies ?? const <FavoriteMovie>[])
            .where((favorite) => favorite.removed != true)
            .length;
    if (activeFavouriteCount >= maxFavouriteMovies) {
      if (context.mounted) {
        showFavouriteLimitPrompt(
          context,
          type: FavouriteLimitType.movie,
          onSpaceMade: () => addToFavourites(item),
        );
      }
      return;
    }

    try {
      final addedFavorite = await _service.addToFavorites(user.id, movieId);
      await analytics.movieFavourited();
      if (!context.mounted || authProvider.dbUser?.id != user.id) return;
      final updatedFavorites =
          List<FavoriteMovie>.from(authProvider.dbUser!.favoriteMovies ?? []);
      if (!updatedFavorites.any((f) => f.movieId == movieId)) {
        updatedFavorites.add(addedFavorite);
      }

      authProvider.updateUserList(favoriteMovies: updatedFavorites);
      authProvider.markChanged(ActivityArea.recommendations);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showFlixieToast(
          FlixieToast(
            type: FlixieToastType.success,
            content: Text(context.l10n
                .addedToFavourites2((item.movie?.title ?? "Film").toString())),
            backgroundColor: context.colors.surfaceElevated,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error adding to favorites: $e');
      if (context.mounted) {
        if (isFavouriteLimitError(e)) {
          showFavouriteLimitPrompt(
            context,
            type: FavouriteLimitType.movie,
            onSpaceMade: () => addToFavourites(item),
          );
        } else {
          ScaffoldMessenger.of(context).showFlixieToast(
            FlixieToast(
              type: FlixieToastType.error,
              content: Text(context.l10n.failedToAddToFavourites),
              backgroundColor: context.colors.danger,
            ),
          );
        }
      }
    }
  }

  Future<void> addToList(WatchlistMovie item) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .9),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddToListSheet(movieId: item.movieId),
    );
  }

  void requestWatch(WatchlistMovie item) {
    final auth = context.read<AuthProvider>();
    final friends = auth.cachedFriends?.friendships ?? [];
    final userId = auth.dbUser?.id;
    if (userId == null) return;

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .9),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => MovieWatchRequestSheet(
        movieId: item.movieId,
        movieTitle: item.movie?.title,
        moviePoster: item.movie?.posterPath,
        requesterId: userId,
        friends: friends,
        onSuccess: () {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showFlixieToast(
              FlixieToast(
                  type: FlixieToastType.success,
                  content: const Text('Watch Plan saved')),
            );
          }
        },
        onError: () {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showFlixieToast(
              FlixieToast(
                  type: FlixieToastType.error,
                  content: const Text('Failed to send Watch Plan')),
            );
          }
        },
      ),
    );
  }

  Future<void> removeShow(WatchlistShowEntry item) async {
    final authProvider = context.read<AuthProvider>();
    final user = authProvider.dbUser;
    if (user == null) return;
    try {
      await _service.removeShowFromWatchlist(user.id, item.showId);
      if (!context.mounted || authProvider.dbUser?.id != user.id) return;
      final currentIds =
          _watchlist.allShowWatchlist.map((show) => show.showId).toSet();
      final updated =
          List<dynamic>.from(_watchlist.user?.showWatchlist ?? const [])
            ..removeWhere((entry) {
              if (entry is! Map) return false;
              final id = watchlistInt(entry['showId']);
              return id == item.showId || !currentIds.contains(id);
            });
      authProvider.updateUserList(showWatchlist: updated);
      if (!context.mounted) return;
      _watchlist.removeShow(item.showId);
      ScaffoldMessenger.of(context).showFlixieToast(
        FlixieToast(
            type: FlixieToastType.success,
            content: Text('${item.title} removed from watchlist')),
      );
    } catch (error) {
      logger.w('[Watchlist] Show removal failed: $error');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showFlixieToast(
        FlixieToast(
            type: FlixieToastType.error,
            content: const Text('Couldn’t remove show from watchlist'),
            action: SnackBarAction(
                label: 'Retry',
                onPressed: () {
                  if (context.mounted) removeShow(item);
                })),
      );
    }
  }
}
