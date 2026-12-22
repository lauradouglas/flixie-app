import 'rewatch_reflection_flow.dart';
import 'watch_log_feedback.dart';
import 'package:flixie_app/features/watchlist/presentation/watchlist_save_feedback.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/l10n/localization.dart';
import 'dart:async';
import '../../taste/data/taste_setup_store.dart';
import '../../watchlist/data/guest_watchlist_store.dart';
import 'widgets/title_rating_editor.dart';
import 'package:go_router/go_router.dart';
import 'widgets/unreleased_movie_prompt.dart';
import 'package:flixie_app/features/movies/presentation/widgets/external_watch_invite_sheet.dart';
import 'package:flixie_app/features/movies/models/external_watch_invite.dart';
import 'package:uuid/uuid.dart';
import 'package:flixie_app/features/movies/models/watch_log_details.dart';
import 'package:flixie_app/features/social/data/friend_service.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/movies/data/movie_watch_plan_choice.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/features/profile/presentation/widgets/favourite_ranking_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/models/favorite_movie.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/review.dart';
import 'package:flixie_app/core/utils/favourite_limits.dart';
import 'package:flixie_app/features/profile/presentation/widgets/favourite_limit_sheet.dart';
import 'package:flixie_app/models/watched_movie.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/core/reviews/app_review_service.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/features/movies/presentation/widgets/add_to_list_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_log_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/write_review_sheet.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/analytics/recommendation_attribution.dart';

import 'controllers/movie_detail_controller.dart';

/// Sheets, persisted save/log/rating/review actions and their user feedback.
/// A flow is scoped to the movie load generation and viewer that invoked it.
class MovieDetailActionFlow {
  MovieDetailActionFlow(
      {required this.context, required this.data, this.recommendation})
      : _generation = data.generation,
        _viewer = data.auth.dbUser?.id;
  final BuildContext context;
  final MovieDetailController data;
  final RecommendationAttribution? recommendation;
  final int _generation;
  final String? _viewer;
  bool get isCurrent =>
      context.mounted &&
      !data.isDisposed &&
      data.generation == _generation &&
      data.auth.dbUser?.id == _viewer;

  void _tasteReady() {
    if (!isCurrent) return;
    final id = context.read<AuthProvider>().dbUser?.id;
    if (id != null) {
      unawaited(const TasteSetupStore().enable(id).catchError((Object _) {}));
    }
  }

  Future<void> toggleWatchlist({bool offerUndo = true}) async {
    if (!await GuestAccess.require(context,
        title: 'Save this film for later',
        message:
            'Create an account to keep your watchlist and come back to this film whenever you’re ready.',
        path: '/movies/${data.movieId}',
        mediaTitle: data.movie?.title,
        mediaPoster: data.movie?.posterPath,
        intent: 'watchlist')) {
      if (isCurrent && data.auth.dbUser == null) {
        data.change(() => data.inWatchlist =
            GuestWatchlistStore.instance.homeKeys.contains(data.movieId));
      }
      return;
    }
    if (!context.mounted) return;
    if (!context.mounted || !isCurrent || data.currentlyUpdating != null) {
      return;
    }
    final authProvider = context.read<AuthProvider>();
    final analytics = context.read<AnalyticsController>();
    final user = authProvider.dbUser;
    final movieId = data.movieId;

    if (user == null || movieId == null) return;

    data.change(() => data.currentlyUpdating = ListUpdateType.watchlist);

    try {
      final result = await (data.inWatchlist
          ? data.actions.removeFromWatchlist(user.id, movieId)
          : data.actions.addToWatchlist(user.id, movieId));
      if (data.inWatchlist) {
        await analytics.watchlistRemoved(
          contentType: 'movie',
          contentId: movieId,
          source: 'movie_detail',
        );
      } else {
        await analytics.watchlistAdded(
          contentType: 'movie',
          contentId: movieId,
          source: 'movie_detail',
        );
        final recommendation = this.recommendation;
        if (recommendation != null) {
          await analytics.recommendationSaved(
            attribution: recommendation,
          );
        }
        await AppReviewService.recordMovieInteraction(
          user.id,
          hasCompletedSetup: user.completedSetup,
          eventId: 'watchlist:movie:$movieId',
        );
      }

      // Successfully updated on server, toggle UI state and update user list
      if (context.mounted && isCurrent) {
        HapticFeedback.lightImpact();
        data.change(() {
          data.inWatchlist = !data.inWatchlist;
          data.currentlyUpdating = null;
        });

        // Keep existing entries, then append or remove the affected entry.
        final currentWatchlist =
            List<WatchlistMovie>.from(user.movieWatchlist ?? []);

        if (data.inWatchlist) {
          // Added
          currentWatchlist.removeWhere((item) => item.movieId == movieId);
          final details = data.movie;
          currentWatchlist.add(details == null
              ? result
              : WatchlistMovie.fromJson({
                  ...result.toJson(),
                  'movie': {
                    ...details.toJson(),
                    ...?result.movie?.toJson(),
                    'releaseDate':
                        result.movie?.releaseDate ?? details.releaseDate,
                    'runtime': result.movie?.runtime ?? details.runtime,
                    'voteAverage':
                        result.movie?.voteAverage ?? details.voteAverage,
                    'genres':
                        details.genres?.map((genre) => genre.name).toList() ??
                            [],
                  },
                }));
          _tasteReady();
          authProvider.updateUserList(movieWatchlist: currentWatchlist);
          authProvider.markChanged(ActivityArea.watchlist);
        } else {
          // Removed
          currentWatchlist.removeWhere((item) => item.movieId == movieId);
          authProvider.updateUserList(movieWatchlist: currentWatchlist);
          authProvider.markChanged(ActivityArea.watchlist);
          // Offer to mark as watched if not already
          if (context.mounted && offerUndo && !data.isWatched && isCurrent) {
            final markWatched = await showFlixiePromptSheet<bool>(
              context: context,
              builder: (ctx) => FlixiePromptSheetContent(
                title: Text('Did you watch it?',
                    style: TextStyle(color: context.colors.light)),
                content: Text('Want to add this to your watched list?',
                    style: TextStyle(color: context.colors.medium)),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text('No',
                        style: TextStyle(color: context.colors.medium)),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Yes!',
                        style: TextStyle(color: FlixieColors.primary)),
                  ),
                ],
              ),
            );
            if (context.mounted && markWatched == true && isCurrent) {
              final committed = await showLogWatchSheet();
              if (context.mounted && committed && isCurrent) {
                data.change(() => data.isWatched = true);
              }
            }
          }
        }
        if (context.mounted && isCurrent) {
          final savedState = data.inWatchlist;
          if (savedState && user.completedSetup) {
            await showWatchlistSaveFeedback(context,
                owner: user.id,
                movie: currentWatchlist
                        .lastWhere((item) => item.movieId == movieId)
                        .movie ??
                    WatchlistMovieDetails(
                        id: movieId,
                        title: data.movie?.title ?? 'Film',
                        posterPath: data.movie?.posterPath),
                isCurrent: () => isCurrent,
                quietAction: offerUndo
                    ? SnackBarAction(
                        label: 'Undo',
                        onPressed: () {
                          if (context.mounted &&
                              isCurrent &&
                              data.currentlyUpdating == null &&
                              data.inWatchlist) {
                            toggleWatchlist(offerUndo: false);
                          }
                        })
                    : null);
          } else {
            ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
              type: FlixieToastType.success,
              content: Text(savedState
                  ? (GuestAccess.bookmarkSetupPath != null
                      ? '${data.movie?.title ?? 'Title'} is on your watchlist'
                      : 'Added to watchlist')
                  : 'Removed from watchlist'),
              action: savedState &&
                      !user.completedSetup &&
                      GuestAccess.bookmarkSetupPath != null
                  ? SnackBarAction(
                      label: 'Set up Flixie',
                      onPressed: () {
                        if (context.mounted) context.go('/onboarding');
                      })
                  : offerUndo
                      ? SnackBarAction(
                          label: 'Undo',
                          onPressed: () {
                            if (context.mounted &&
                                isCurrent &&
                                data.currentlyUpdating == null &&
                                data.inWatchlist == savedState) {
                              toggleWatchlist(offerUndo: false);
                            }
                          })
                      : null,
            ));
          }
        }
      }
    } catch (e) {
      logger.e('Error toggling watchlist: $e');
      if (context.mounted && isCurrent) {
        data.change(() => data.currentlyUpdating = null);
        ScaffoldMessenger.of(context).showFlixieToast(
          FlixieToast(
              type: FlixieToastType.error,
              content: const Text('Couldn’t update your watchlist'),
              action: SnackBarAction(
                  label: 'Retry',
                  onPressed: () {
                    if (context.mounted &&
                        isCurrent &&
                        data.currentlyUpdating == null) {
                      toggleWatchlist();
                    }
                  })),
        );
      }
    }
  }

  Future<void> toggleFavorite({bool offerUndo = true}) async {
    if (!await GuestAccess.require(context,
        title: context.l10n.saveYourFavourites,
        path: '/movies/${data.movieId}',
        mediaTitle: data.movie?.title,
        mediaPoster: data.movie?.posterPath,
        intent: 'favorite')) {
      return;
    }
    if (!context.mounted) return;
    if (!context.mounted || !isCurrent || data.currentlyUpdating != null) {
      return;
    }
    final authProvider = context.read<AuthProvider>();
    final analytics = context.read<AnalyticsController>();
    final user = authProvider.dbUser;
    final movieId = data.movieId;

    if (user == null || movieId == null) return;

    final activeFavouriteCount =
        (user.favoriteMovies ?? const <FavoriteMovie>[])
            .where((favorite) => favorite.removed != true)
            .length;
    if (!data.isFavorite && activeFavouriteCount >= maxFavouriteMovies) {
      showFavouriteLimitPrompt(
        context,
        type: FavouriteLimitType.movie,
        onSpaceMade: toggleFavorite,
      );
      return;
    }

    data.change(() => data.currentlyUpdating = ListUpdateType.favorite);
    try {
      final FavoriteMovie? addedFavorite;
      if (data.isFavorite) {
        await data.actions.removeFromFavorites(user.id, movieId);
        await analytics.movieUnfavourited(
            source: 'movie_detail', recommendation: recommendation);
        addedFavorite = null;
      } else {
        addedFavorite = await data.actions.addToFavorites(user.id, movieId);
        await analytics.movieFavourited(
            source: 'movie_detail', recommendation: recommendation);
      }

      // Successfully updated on server, toggle UI state and update user list
      if (context.mounted && isCurrent) {
        HapticFeedback.lightImpact();
        data.change(() {
          data.isFavorite = !data.isFavorite;
          data.currentlyUpdating = null;
        });

        List<FavoriteMovie> updatedFavorites;
        if (data.isFavorite) {
          // Added
          updatedFavorites =
              List<FavoriteMovie>.from(user.favoriteMovies ?? []);
          if (addedFavorite != null &&
              !updatedFavorites.any((f) => f.movieId == movieId)) {
            updatedFavorites.add(addedFavorite);
          }
          authProvider.markChanged(ActivityArea.recommendations);
          _tasteReady();
        } else {
          // Removed
          updatedFavorites = (user.favoriteMovies ?? [])
              .where((f) => f.movieId != movieId)
              .toList();
        }
        authProvider.updateUserList(favoriteMovies: updatedFavorites);
        final savedState = data.isFavorite;
        ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
          type: FlixieToastType.success,
          content: Text(savedState
              ? context.l10n.addedToFavourites
              : context.l10n.removedFromFavourites),
          action: savedState
              ? SnackBarAction(
                  label: 'Rank',
                  onPressed: () {
                    if (context.mounted && isCurrent) {
                      showFavouriteRankingSheet(context, shows: false);
                    }
                  })
              : offerUndo
                  ? SnackBarAction(
                      label: 'Undo',
                      onPressed: () {
                        if (context.mounted &&
                            isCurrent &&
                            data.currentlyUpdating == null &&
                            data.isFavorite == savedState) {
                          toggleFavorite(offerUndo: false);
                        }
                      })
                  : null,
        ));
      }
    } catch (e) {
      logger.e('Error toggling favorite: $e');
      if (context.mounted && isCurrent) {
        data.change(() => data.currentlyUpdating = null);
        if (isFavouriteLimitError(e)) {
          showFavouriteLimitPrompt(
            context,
            type: FavouriteLimitType.movie,
            onSpaceMade: toggleFavorite,
          );
        } else {
          ScaffoldMessenger.of(context).showFlixieToast(
            FlixieToast(
                type: FlixieToastType.error,
                content: Text(context.l10n.couldnTUpdateYourFavourites),
                action: SnackBarAction(
                    label: 'Retry',
                    onPressed: () {
                      if (context.mounted &&
                          isCurrent &&
                          data.currentlyUpdating == null) {
                        toggleFavorite();
                      }
                    })),
          );
        }
      }
    }
  }

  Future<void> showAddToListSheet() async {
    if (!await GuestAccess.require(context,
        title: 'Build your film lists',
        path: '/movies/${data.movieId}',
        intent: 'list')) {
      return;
    }
    if (!context.mounted) return;
    final userId = context.read<AuthProvider>().dbUser?.id;
    final movieId = data.movieId;
    if (movieId == null) return;
    await showModalBottomSheet<void>(
      useRootNavigator: true,
      useSafeArea: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => AddToListSheet(
        movieId: movieId,
        movieTitle: data.movie?.title,
        moviePosterPath: data.movie?.posterPath,
        movieReleaseDate: data.movie?.releaseDate,
        movieRuntimeMinutes: data.movie?.runtime,
        movieRatingLabel: !hideMovieRatings(sheetContext, movieId) &&
                data.movie?.tmdbVoteAverage != null
            ? 'TMDB ${data.movie!.tmdbVoteAverage!.toStringAsFixed(1)}/10'
            : null,
      ),
    );
    if (userId != null) {
      await data.loadListsContainingMovie(userId, movieId);
    }
  }

  Future<void> showRatingSheet() async {
    if (!await GuestAccess.require(context,
        title: 'Rate this film',
        path: '/movies/${data.movieId}',
        intent: 'rate',
        mediaTitle: data.movie?.title,
        mediaPoster: data.movie?.posterPath)) {
      return;
    }
    if (!context.mounted || !isCurrent) return;
    final auth = context.read<AuthProvider>();
    final analytics = context.read<AnalyticsController?>();
    final userId = auth.dbUser?.id;
    final movieId = data.movieId;
    if (userId == null || movieId == null) return;
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheet) => ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * .85),
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: TitleRatingEditor(
                  title: 'How was ${data.movie?.title ?? 'the film'}?',
                  initialRating: data.userRating,
                  onSave: (rating, recommendation) async {
                    await MovieService().addMovieRating(
                        movieId,
                        userId,
                        rating,
                        recommendation == null || recommendation == 'neutral'
                            ? null
                            : recommendation == 'recommend');
                    if (!isCurrent || !sheet.mounted) return;
                    data.change(() => data.userRating = rating);
                    auth.markChanged(ActivityArea.recommendations);
                    _tasteReady();
                    analytics
                        ?.ratingAdded(
                            contentType: 'movie',
                            contentId: movieId,
                            source: 'movie_detail',
                            recommendationChoice: recommendation,
                            recommendation: this.recommendation)
                        .catchError((Object _) {});
                    Navigator.pop(sheet);
                  }))),
    );
  }

  Future<bool> showLogWatchSheet({MovieWatchEntry? entry}) async {
    if (!await GuestAccess.require(context,
        title: 'Log your film entry',
        message:
            'Create an account to log when you watched this film, add a rating and keep your film diary.',
        path: '/movies/${data.movieId}',
        mediaTitle: data.movie?.title,
        mediaPoster: data.movie?.posterPath,
        intent: 'log')) {
      return false;
    }
    if (!context.mounted) return false;
    final movieId = data.movieId;
    final authProvider = context.read<AuthProvider>();
    final analytics = context.read<AnalyticsController>();
    final movieService = context.read<MovieService>();
    final userId = authProvider.dbUser?.id;
    if (movieId == null || userId == null) return false;
    final plans =
        entry == null ? MovieWatchPlanChoice.load(userId, movieId) : null;
    MovieWatchPlanChoice? selectedPlan;
    var didSubmit = false;
    var writeReview = false;
    String? reviewWatchEntryId = entry?.id;
    double? reviewRating;
    bool? reviewRecommended;
    final draftId = const Uuid().v4();
    var details = const WatchLogDetails();
    MovieWatchEntry? newlySavedWatch;
    List<MovieWatchEntry>? savedHistory;
    ExternalWatchInvite? invite = entry?.externalInvite;
    await showMovieWatchLogSheet<void>(
      movieId: movieId,
      movieTitle: data.movie?.title,
      releaseDate: data.movie?.releaseDate,
      status: data.movie?.status,
      editingExisting: entry != null,
      context: context,
      builder: (_) => RewatchLogSheet(
        movieTitle: data.movie?.title,
        loadFriends: (entry?.externalInvite == null)
            ? () async => (await FriendService.getFriends(userId)).friendships
            : null,
        onDetailsChanged: (value) => details = value,
        initial: entry,
        watchPlans: plans,
        onPlanSelected: (plan) => selectedPlan = plan,
        isRewatch: entry == null && data.movieWatchHistory.isNotEmpty,
        previousWatch: entry == null && data.movieWatchHistory.isNotEmpty
            ? data.movieWatchHistory.first
            : null,
        showReviewOption: true,
        onReviewSelected: (selected) => writeReview = selected,
        onSubmit: ({
          required String? watchedAt,
          required double? rating,
          required bool? recommended,
          required String? notes,
        }) async {
          if (!isCurrent) {
            throw StateError('Your session has changed. Reopen the watch log.');
          }
          try {
            reviewRating = rating;
            reviewRecommended = recommended;
            if (entry == null) {
              if (selectedPlan != null) {
                await selectedPlan!.save(
                    watchedAtCinema: details.watchedAtCinema,
                    watchedAt: watchedAt,
                    rating: rating,
                    recommended: recommended,
                    notes: notes);
              } else {
                final savedWatch = await data.actions.logMovieWatch(
                  userId,
                  LogMovieWatchRequest(
                    watchedAtCinema: details.watchedAtCinema,
                    draftId: draftId,
                    companionId: details.companion?.id,
                    companionIds:
                        details.companions.map((friend) => friend.id).toList(),
                    externalCompanionName: details.externalCompanionName,
                    movieId: movieId,
                    watchedAt: watchedAt,
                    rating: rating,
                    recommended: recommended,
                    notes: notes,
                  ),
                );
                newlySavedWatch = savedWatch;
                reviewWatchEntryId = savedWatch.id;
                invite = savedWatch.externalInvite;
              }
              if (context.mounted && isCurrent) {
                context.read<WatchSoonController?>()?.watchLogged(movieId);
              }
              didSubmit = true;
              // Also mark the movie as watched in the main watched list and
              // update local user state, then offer to remove from watchlist.
              final watchedResult =
                  await data.actions.addToWatched(userId, movieId);
              if (!context.mounted || !isCurrent) return;
              final user = authProvider.dbUser;
              final updatedWatched =
                  List<WatchedMovie>.from(user?.watchedMovies ?? []);
              updatedWatched.removeWhere((item) => item.movieId == movieId);
              updatedWatched.add(watchedResult ??
                  WatchedMovie(
                    id: '',
                    userId: userId,
                    movieId: movieId,
                    watchedAt: DateTime.now().toIso8601String(),
                  ));
              authProvider.updateUserList(watchedMovies: updatedWatched);
              authProvider.markWatchLogged(libraryUpdated: true);
              _tasteReady();
              didSubmit = true;
              // Offer watchlist removal if applicable
              if (context.mounted && data.inWatchlist && isCurrent) {
                final remove = await showFlixiePromptSheet<bool>(
                  context: context,
                  builder: (ctx) => FlixiePromptSheetContent(
                    title: Text('Remove from Watchlist?',
                        style: TextStyle(color: context.colors.light)),
                    content: Text(
                        "This film is in your watchlist. Remove it now that you've watched it?",
                        style: TextStyle(color: context.colors.medium)),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text('Keep it',
                            style: TextStyle(color: context.colors.medium)),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Remove',
                            style: TextStyle(color: FlixieColors.primary)),
                      ),
                    ],
                  ),
                );
                if (context.mounted && remove == true && isCurrent) {
                  await data.actions.removeFromWatchlist(userId, movieId);
                  await analytics.watchlistItemRemoved(source: 'movie_detail');
                  await analytics.movieRemovedFromWatchlist();
                  final updatedWatchlist =
                      (authProvider.dbUser?.movieWatchlist ?? [])
                          .where((item) => item.movieId != movieId)
                          .toList();
                  if (context.mounted && isCurrent) {
                    data.change(() => data.inWatchlist = false);
                  }
                  authProvider.updateUserList(
                      movieWatchlist: updatedWatchlist,
                      watchedMovies: updatedWatched);
                  authProvider.markChanged(ActivityArea.watchlist);
                }
              }
            } else {
              final updatedWatch = await data.actions.updateMovieWatch(
                userId,
                entry.id,
                UpdateMovieWatchRequest(
                  watchedAtCinema: details.watchedAtCinema,
                  companionIds:
                      details.companions.map((friend) => friend.id).toList(),
                  companionId:
                      entry.planId == null ? details.companion?.id : null,
                  externalCompanionName: details.externalCompanionName,
                  draftId: draftId,
                  movieId: movieId,
                  watchedAt: watchedAt,
                  rating: rating,
                  recommended: recommended,
                  notes: notes,
                ),
              );
              invite = updatedWatch.externalInvite;
              didSubmit = true;
              if (isCurrent && authProvider.dbUser?.id == userId) {
                authProvider.markChanged(ActivityArea.diary,
                    {ActivityArea.recommendations, ActivityArea.challenges});
              }
            }
            if (entry == null) {
              await analytics.watchLogged(
                contentType: 'movie',
                contentId: movieId,
                source: 'movie_detail',
                recommended: recommended,
                recommendation: this.recommendation,
              );
              final recommendation = this.recommendation;
              if (recommendation != null) {
                await analytics.recommendationWatched(
                  attribution: recommendation,
                );
              }
              if (rating != null) {
                await analytics.ratingAdded(
                  contentType: 'movie',
                  contentId: movieId,
                  source: recommendation?.source ?? 'movie_detail',
                  recommendation: recommendation,
                );
              }
            }
            if (entry != null && recommended != null) {
              await analytics.recommendationGiven(
                  contentType: 'movie',
                  contentId: movieId,
                  choice: recommended ? 'recommend' : 'avoid',
                  source: 'movie_detail',
                  recommendation: recommendation);
            }
            if (!context.mounted || !isCurrent) return;
            await data.loadWatchHistory(userId, movieId);
            if (!context.mounted || !isCurrent) return;
            // A failed refresh may leave the previous list on screen. Let
            // reflection retry in that case rather than using pre-save data.
            if (data.sectionStates['history'] == null &&
                data.watchHistoryLoaded) {
              savedHistory = data.movieWatchHistory;
            }
            if (selectedPlan != null) {
              final planId = selectedPlan!.id.split(':').last;
              reviewWatchEntryId = data.movieWatchHistory
                  .where((watch) => watch.planId == planId)
                  .firstOrNull
                  ?.id;
            }
            movieService.evictMovieCore(movieId);
            final updatedMovie =
                await movieService.getMovieById(movieId, userId: userId);
            if (context.mounted && isCurrent) {
              data.change(() {
                data.isWatched = true;
                data.movie = updatedMovie;
                if (rating != null) data.userRating = rating.round();
              });
              if (entry != null) {
                ScaffoldMessenger.of(context).showFlixieToast(
                  FlixieToast(
                    type: FlixieToastType.success,
                    content: const Text('Watch entry updated'),
                  ),
                );
              }
            }
          } catch (e) {
            if (didSubmit) {
              logger.w('Watch saved; a follow-up refresh was unavailable: $e');
              if (context.mounted && isCurrent) {
                authProvider.markWatchLogged(libraryUpdated: false);
                _tasteReady();
              }
              return;
            }
            didSubmit = false;
            if (context.mounted && isCurrent) {
              ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
                  type: FlixieToastType.error,
                  content: Text('Unable to save watch entry: $e')));
            }
            rethrow;
          }
        },
      ),
    );
    if (!context.mounted || !isCurrent) return didSubmit;
    if (context.mounted && didSubmit && writeReview && isCurrent) {
      await showWriteReviewSheet(
        context,
        watchEntryId: reviewWatchEntryId,
        initialRating: reviewRating,
        initialRecommended: reviewRecommended,
        initialReview: entry,
      );
    }
    newlySavedWatch ??= entry == null
        ? data.movieWatchHistory
            .where((watch) => watch.id == reviewWatchEntryId)
            .firstOrNull
        : null;
    if (entry == null &&
        didSubmit &&
        newlySavedWatch != null &&
        isCurrent &&
        context.mounted) {
      await offerRewatchReflection(context,
          userId: userId,
          saved: newlySavedWatch!,
          history: savedHistory,
          movieTitle: data.movie?.title);
    }
    if (context.mounted &&
        isCurrent &&
        didSubmit &&
        invite?.available == true) {
      await showExternalWatchInviteSheet(
          context, invite!, data.movie?.title ?? 'this film');
    }
    if (didSubmit) {
      final user = authProvider.dbUser;
      if (user != null) {
        await AppReviewService.recordMovieInteraction(
          user.id,
          hasCompletedSetup: user.completedSetup,
          eventId: 'watch:movie:$movieId',
        );
      }
    }
    if (entry == null &&
        didSubmit &&
        newlySavedWatch != null &&
        context.mounted &&
        isCurrent) {
      await showWatchLogFeedback(context,
          entry: newlySavedWatch!,
          title: data.movie?.title,
          posterPath: data.movie?.posterPath,
          isCurrent: () => isCurrent,
          allowGuidance: !writeReview &&
              invite?.available != true &&
              data.movieWatchHistory.length < 2);
      // A committed new watch ends with its confirmation. Explicit follow-ups ran above.
      return true;
    }
    return didSubmit;
  }

  Future<void> deleteWatchEntry(MovieWatchEntry entry) async {
    final userId = context.read<AuthProvider>().dbUser?.id;
    final movieId = data.movieId;
    if (userId == null || movieId == null) return;
    try {
      await data.actions.deleteMovieWatch(userId, entry.id);
      if (!context.mounted || !isCurrent) return;
      data.change(() {
        data.movieWatchHistory.removeWhere((watch) => watch.id == entry.id);
        data.isWatched = data.movieWatchHistory.isNotEmpty;
      });
      final auth = context.read<AuthProvider>();
      if (!data.isWatched) {
        auth.updateUserList(
            watchedMovies: (auth.dbUser?.watchedMovies ?? [])
                .where((movie) => movie.movieId != movieId)
                .toList());
      }
      auth.markChanged(ActivityArea.diary,
          {ActivityArea.recommendations, ActivityArea.challenges});
      _tasteReady();
      await data.loadWatchHistory(userId, movieId);
      if (context.mounted && isCurrent) {
        ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
            type: FlixieToastType.success,
            content: const Text('Watch entry deleted')));
      }
    } catch (e) {
      if (context.mounted && isCurrent) {
        ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
            type: FlixieToastType.error,
            content: Text('Unable to delete watch entry: $e')));
      }
    }
  }

  Future<void> showWriteReviewSheet(
    BuildContext context, {
    String? watchEntryId,
    double? initialRating,
    bool? initialRecommended,
    MovieWatchEntry? initialReview,
  }) async {
    if (!await GuestAccess.require(context,
        title: 'Share your thoughts',
        message:
            'Create an account to write your review and discuss it with other film fans.',
        path: '/movies/${data.movieId}',
        mediaTitle: data.movie?.title,
        mediaPoster: data.movie?.posterPath,
        intent: 'review')) {
      return;
    }
    if (!context.mounted) return;
    final user = context.read<AuthProvider>().dbUser;
    if (user == null) return;
    final movieId = data.movieId;
    if (movieId == null) return;

    if (watchEntryId == null && initialReview == null) {
      if (!await confirmUnreleasedMovie(context,
          title: data.movie?.title,
          releaseDate: data.movie?.releaseDate,
          status: data.movie?.status)) {
        return;
      }
      if (!context.mounted || !isCurrent) return;
    }

    await showModalBottomSheet<Review>(
      useSafeArea: true,
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => WriteReviewSheet(
        movieId: movieId,
        mediaTitle: data.movie?.title,
        mediaPoster: data.movie?.posterPath,
        initialWatchedAt: data.movieWatchHistory
            .where((entry) => entry.id == watchEntryId)
            .firstOrNull
            ?.watchedAt,
        watchEntryId: watchEntryId,
        watchEntries: data.movieWatchHistory,
        initialTitle: initialReview?.reviewTitle ?? '',
        initialBody: initialReview?.reviewBody ?? '',
        initialContainsSpoilers: initialReview?.reviewContainsSpoilers ?? false,
        userId: user.id,
        initialRating: initialRating ?? data.userRating?.toDouble(),
        initialRecommended: initialRecommended,
        onSubmitted: (review) {
          if (!context.mounted || !isCurrent) return;
          final auth = context.read<AuthProvider>();
          data.change(() => data.reviews = [
                review,
                ...data.reviews.where((item) => item.id != review.id)
              ]);
          // A companion review can be posted without an open detail page.
          // Only a count supplied by the summary needs another request.
          if (initialReview == null &&
              data.friendSummary?.reviewCount != null &&
              !data.loadedSections.contains('reviews')) {
            unawaited(data.loadFriendSummary(movieId));
          }
          auth.invalidateCachedReviews();
          auth.markChanged(ActivityArea.recommendations);
          _tasteReady();
        },
      ),
    );
  }
}
