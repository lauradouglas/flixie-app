import 'package:flixie_app/features/movies/presentation/rewatch_reflection_flow.dart';
import 'package:flixie_app/features/movies/presentation/watch_log_feedback.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/features/movies/models/watch_log_details.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_entry_review_sheet.dart';
import 'package:flixie_app/core/auth/pending_watch_invite_store.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/models/friendship.dart';
import '../widgets/social_account_sheet.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/models/watch_request.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/auth/push_notification_service.dart';
import 'package:flixie_app/features/social/data/request_service.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/core/reviews/app_review_service.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_log_sheet.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/features/sharing/models/share_card_data.dart';
import 'package:flixie_app/features/sharing/presentation/share_card_sheet.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/friend_plan/friend_watch_plan_types.dart';

import 'watch_request_action_context.dart';

class WatchRequestCompletionFlow extends WatchRequestActionContext {
  WatchRequestCompletionFlow(
      {required super.context, required super.controller});
  bool _editingReview = false;

  Future<void> editReview(WatchRequest request) async {
    if (!mounted || _editingReview || controller.busy(request.id)) return;
    final userId = controller.viewer;
    final movieId = request.movieId;
    final entry = request.watchConfirmations
        .where((item) => item.userId == userId && item.watched)
        .firstOrNull;
    if (userId == null || movieId == null || entry?.watchEntryId == null) {
      return;
    }
    _editingReview = true;
    try {
      await showWatchEntryReviewSheet(context,
          userId: userId,
          movieId: movieId,
          mediaTitle: request.movie?.title,
          mediaPoster: request.movie?.posterPath,
          watchedAt: entry!.watchedAt,
          watchEntryId: entry.watchEntryId,
          rating: entry.rating?.toDouble(),
          recommended: entry.recommended,
          initialTitle: entry.reviewTitle,
          initialBody: entry.reviewBody,
          initialContainsSpoilers: entry.reviewContainsSpoilers);
      if (mounted) await refreshRequestState(request, userId);
    } finally {
      _editingReview = false;
    }
  }

  Future<void> confirmWatched(WatchRequest request) async {
    if (!context.mounted || !controller.owns) return;
    final userId = context.read<AuthProvider>().dbUser?.id;
    final analytics = context.read<AnalyticsController>();
    final movieService = context.read<MovieService>();
    if (userId == null || userId.isEmpty) return;
    final hasCompletedSetup =
        context.read<AuthProvider>().dbUser?.completedSetup == true;
    final existing = request.watchConfirmations
        .where((c) => c.userId == userId && c.watched)
        .firstOrNull;
    var saved = false;
    var details = const WatchLogDetails();
    var writeReview = false;
    String? reviewWatchEntryId, reviewWatchedAt;
    int? savedRating;
    bool? savedRecommended;
    String? savedNote;
    await showMovieWatchLogSheet<void>(
      movieId: request.movieId,
      movieTitle: request.movie?.title,
      editingExisting: existing != null,
      context: context,
      builder: (_) => SocialAccountSheet(
          viewer: controller.viewer,
          child: RewatchLogSheet(
            onDetailsChanged: (value) => details = value,
            isPlanReview: true,
            showCinemaOption: request.movieId != null,
            movieTitle: request.movie?.title,
            companions: request.isSharedViewing
                ? [
                    for (final person
                        in request.viewingPeople.where((p) => p.id != userId))
                      FriendshipUser(
                          id: person.id,
                          username: person.username,
                          avatar: person.avatar,
                          profileBadges: person.profileBadges)
                  ]
                : const [],
            companion: request.otherUser(userId) == null
                ? null
                : FriendshipUser(
                    id: request.otherUser(userId)!.id,
                    username: request.otherUser(userId)!.username,
                    avatar: request.otherUser(userId)!.avatar,
                    profileBadges: request.otherUser(userId)!.profileBadges),
            initialWatchedAt: request.watchConfirmations
                .where((c) => c.userId != userId)
                .firstOrNull
                ?.watchedAt,
            initialDateUnknown: request.watchConfirmations.isNotEmpty &&
                request.watchConfirmations.first.watchedAt == null,
            initial: existing == null
                ? null
                : MovieWatchEntry(
                    id: existing.watchEntryId ?? existing.id,
                    watchedAtCinema: existing.watchedAtCinema,
                    watchedAt: existing.watchedAt,
                    reviewBody: existing.reviewBody,
                    reviewTitle: existing.reviewTitle,
                    reviewContainsSpoilers: existing.reviewContainsSpoilers,
                    userId: userId,
                    movieId: request.movieId ?? 0,
                    rating: existing.rating?.toDouble(),
                    recommended: existing.recommended,
                    notes: existing.watchComment,
                    removed: false,
                  ),
            showReviewOption: request.movieId != null,
            onReviewSelected: (value) => writeReview = value,
            onSubmit: ({
              required watchedAt,
              required rating,
              required recommended,
              required notes,
            }) async {
              savedRating = rating?.round();
              savedRecommended = recommended;
              savedNote = notes;
              await runAction(request, FriendWatchPlanAction.completing,
                  () async {
                final state = await RequestService.confirmWatchRequest(
                  watchRequestId: request.id,
                  watchedAtCinema: details.watchedAtCinema,
                  userId: userId,
                  watched: true,
                  rating: rating?.round(),
                  reviewText: notes ?? '',
                  watchComment: notes,
                  watchedAt: watchedAt,
                  recommended: recommended,
                );
                final savedConfirmation = state.request.watchConfirmations
                    .where((item) => item.userId == userId && item.watched)
                    .firstOrNull;
                reviewWatchEntryId = savedConfirmation?.watchEntryId;
                reviewWatchedAt = savedConfirmation?.watchedAt;
                if (!context.mounted || !controller.owns) return;
                // The watch-plan endpoint also performs this sync, but verify it
                // through the movie endpoint as a compatibility safeguard for
                // local/older API deployments. A plan rating should always become
                // the user's overall rating for that movie.
                final movieId = state.request.movieId;
                if (savedRating != null && movieId != null) {
                  try {
                    final overallRating =
                        await movieService.getUserMovieRating(movieId, userId);
                    if (!context.mounted || !controller.owns) return;
                    if (overallRating.rating != savedRating ||
                        overallRating.recommended != savedRecommended) {
                      await movieService.addMovieRating(
                        movieId,
                        userId,
                        savedRating!,
                        savedRecommended,
                      );
                    }
                  } catch (error, stackTrace) {
                    logger.w(
                      'Watch plan was saved, but its film rating could not be reconciled.',
                      error: error,
                      stackTrace: stackTrace,
                    );
                  }
                }
                if (!context.mounted || !controller.owns) return;
                replaceRequest(state.request);
                await PushNotificationService.cancelWatchPlanReminders(
                  state.request.id,
                );
                final contentId = state.request.analyticsContentId;
                if (contentId != null) {
                  await analytics.watchLogged(
                    contentType: state.request.analyticsContentType,
                    contentId: contentId,
                    source: 'watch_plan',
                    recommended: recommended,
                    watchPlanId: state.request.id,
                    planType: state.request.analyticsPlanType,
                    participantCount: state.request.analyticsParticipantCount,
                  );
                }
                if (!context.mounted || !controller.owns) return;
                context
                    .read<AuthProvider>()
                    .markWatchLogged(libraryUpdated: false, plans: true);
                if (!request.isCompleted && state.request.isCompleted) {
                  await analytics.watchPlanCompleted(
                    watchPlanId: state.request.id,
                    contentId: state.request.analyticsContentId,
                    contentType: state.request.analyticsContentType,
                    planType: state.request.analyticsPlanType,
                    participantCount: state.request.analyticsParticipantCount,
                    source: 'watch_plan',
                  );
                  await AppReviewService.recordCompletedWatchPlan(
                    userId,
                    eventId: state.request.id,
                    hasCompletedSetup: hasCompletedSetup,
                  );
                }
                saved = true;
              });
            },
          )),
    );
    if (!context.mounted || !controller.owns || !saved) return;
    if (writeReview && request.movieId != null) {
      await showWatchEntryReviewSheet(context,
          userId: userId,
          movieId: request.movieId!,
          mediaTitle: request.movie?.title,
          mediaPoster: request.movie?.posterPath,
          watchedAt: reviewWatchedAt,
          watchEntryId: reviewWatchEntryId,
          rating: savedRating?.toDouble(),
          recommended: savedRecommended,
          initialTitle: existing?.reviewTitle,
          initialBody: existing?.reviewBody,
          initialContainsSpoilers: existing?.reviewContainsSpoilers ?? false);
      if (!context.mounted || !controller.owns) return;
      await refreshRequestState(request, userId);
      if (!context.mounted || !controller.owns) return;
    }
    var reflectionShown = false;
    if (existing == null &&
        request.movieId != null &&
        reviewWatchEntryId != null &&
        context.mounted &&
        controller.owns) {
      context.read<WatchSoonController?>()?.watchLogged(request.movieId!);
      reflectionShown = await offerRewatchReflection(context,
          userId: userId,
          movieTitle: request.movie?.title,
          saved: MovieWatchEntry(
              id: reviewWatchEntryId!,
              userId: userId,
              movieId: request.movieId!,
              watchedAt: reviewWatchedAt,
              rating: savedRating?.toDouble(),
              removed: false));
    }
    final pendingInviteLog = await PendingWatchInviteStore.readLog(userId);
    if (!context.mounted || !controller.owns) return;
    if (pendingInviteLog == request.id) {
      context.go('/watch-entry-saved/${request.id}',
          extra: {'movieTitle': request.movie?.title, 'rating': savedRating});
      return;
    }
    if (existing == null &&
        request.movieId != null &&
        reviewWatchEntryId != null) {
      await showWatchLogFeedback(context,
          entry: MovieWatchEntry(
              id: reviewWatchEntryId!,
              userId: userId,
              movieId: request.movieId!,
              removed: false,
              watchedAt: reviewWatchedAt,
              rating: savedRating?.toDouble(),
              recommended: savedRecommended,
              notes: savedNote,
              watchedAtCinema: details.watchedAtCinema),
          title: request.movie?.title,
          posterPath: request.movie?.posterPath,
          isCurrent: () => controller.owns,
          allowGuidance: !writeReview && !reflectionShown);
      return;
    }
    ScaffoldMessenger.of(context).showFlixieToast(
      FlixieToast(
        type: FlixieToastType.success,
        content: const Text('Watch entry saved to your plan'),
        backgroundColor: context.colors.surfaceElevated,
      ),
    );
    final user = context.read<AuthProvider>().dbUser;
    final movie = request.movie;
    if (savedRating != null && user != null && movie != null) {
      promptShareCard(
        context,
        ShareCardData.rating(
          mediaType: ShareCardMediaType.movie,
          mediaId: movie.id,
          title: movie.title,
          posterPath: movie.posterPath,
          user: user,
          rating: savedRating!,
          recommended: savedRecommended,
          note: savedNote,
        ),
      );
    }
  }
}
