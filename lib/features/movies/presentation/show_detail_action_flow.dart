import 'package:flixie_app/l10n/localization.dart';
import 'package:flixie_app/core/reviews/app_review_service.dart';
import '../data/episode_batch_service.dart';
import 'dart:async';
import '../../taste/data/taste_setup_store.dart';
import '../../watchlist/data/guest_watchlist_store.dart';
import 'widgets/title_rating_editor.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'controllers/show_detail_controller.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import '../models/episode_catch_up.dart';
import 'widgets/episode_catch_up_sheet.dart';
import 'controllers/season_ratings_controller.dart';
import '../data/season_rating_reminder_store.dart';
import '../models/season_rating.dart';
import 'widgets/season_rating_sheet.dart';
import 'package:flixie_app/features/profile/presentation/widgets/favourite_ranking_sheet.dart';
import 'package:flixie_app/features/sharing/models/share_card_data.dart';
import 'package:flixie_app/features/sharing/presentation/share_card_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/models/review.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/utils/favourite_limits.dart';
import 'package:flixie_app/features/profile/presentation/widgets/favourite_limit_sheet.dart';
import 'package:flixie_app/features/movies/data/show_service.dart';
import 'package:flixie_app/features/movies/presentation/widgets/add_show_to_list_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/write_review_sheet.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';

/// TV save/undo actions and sheets, scoped to their initiating viewer/load.
class ShowDetailActionFlow {
  ShowDetailActionFlow(
      {required this.context, required ShowDetailController data})
      : _data = data,
        _generation = data.generation,
        _viewer = data.auth.dbUser?.id;
  final BuildContext context;
  final ShowDetailController _data;
  final int _generation;
  final String? _viewer;
  bool get mounted => context.mounted && _data.owns(_generation, _viewer);

  Future<void> showSeasonRatingSheet(
      SeasonRatingsController ratings, SeasonRating season) async {
    if (!await GuestAccess.require(context,
        title: 'Rate this season',
        message:
            'Create an account to rate individual seasons and keep track of your favourites.',
        path: '/shows/${_data.showId}',
        mediaTitle: _data.show?.name,
        mediaPoster: _data.show?.posterPath,
        intent: 'rate-season',
        selectedSeasonNumber: season.seasonNumber)) {
      return;
    }
    if (!context.mounted || !mounted) return;
    BuildContext? activeSheet;
    ModalRoute<dynamic>? ratingRoute;
    var removed = false;
    void closeIfAccountChanged() {
      if (_data.auth.dbUser?.id != _viewer && activeSheet?.mounted == true) {
        final route = ratingRoute;
        if (route != null && route.isActive) {
          Navigator.of(activeSheet!).removeRoute(route);
        }
      }
    }

    _data.auth.addListener(closeIfAccountChanged);
    try {
      final saved = await showModalBottomSheet<bool>(
          context: context,
          useRootNavigator: true,
          useSafeArea: true,
          isScrollControlled: true,
          isDismissible: false,
          enableDrag: false,
          builder: (sheet) {
            activeSheet = sheet;
            ratingRoute = ModalRoute.of(sheet);
            return SeasonRatingSheet(
                showTitle: _data.show?.name ?? 'Show',
                seasonNumber: season.seasonNumber,
                initialRating: season.userRating,
                overallRating: _data.userRating,
                showId: _data.showId,
                onOverallSaved: (value) {
                  if (mounted) {
                    _data.change(() {
                      _data.userRating = value.score;
                      _data.userRecommendation = value.recommendation;
                    });
                  }
                },
                onSave: (value) async {
                  if (!mounted) throw StateError('Your account changed.');
                  await ratings.save(season.seasonNumber, value);
                  removed = value == null;
                });
          });
      if (saved == true && context.mounted && mounted) {
        ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
            type: FlixieToastType.success,
            content: Text(
                removed ? 'Season rating removed' : 'Season rating saved')));
      }
    } finally {
      _data.auth.removeListener(closeIfAccountChanged);
    }
  }

  void _tasteReady() {
    if (!mounted) return;
    final id = context.read<AuthProvider>().dbUser?.id;
    if (id != null) {
      unawaited(const TasteSetupStore().enable(id).catchError((Object _) {}));
    }
  }

  Future<void> toggleWatchlist({bool offerUndo = true}) async {
    if (!await GuestAccess.require(context,
        title: 'Save this show for later',
        message:
            'Create an account to keep your watchlist and come back to this show whenever you’re ready.',
        path: '/shows/${_data.showId}',
        mediaTitle: _data.show?.name,
        mediaPoster: _data.show?.posterPath,
        intent: 'watchlist')) {
      if (mounted && _data.auth.dbUser == null) {
        _data.change(() => _data.inWatchlist = GuestWatchlistStore
            .instance.homeKeys
            .contains(-(_data.showId ?? 0)));
      }
      return;
    }
    if (!context.mounted) return;
    if (_data.updatingAction != null || !context.mounted || !mounted) return;
    final user = context.read<AuthProvider>().dbUser;
    final analytics = context.read<AnalyticsController>();
    final showId = _data.show?.id;
    if (!mounted || user == null || showId == null) return;

    _data.change(() => _data.updatingAction = ShowDetailAction.watchlist);
    try {
      final nextInWatchlist = !_data.inWatchlist;
      if (_data.inWatchlist) {
        await ShowService.removeFromWatchlist(user.id, showId);
        await analytics.watchlistRemoved(
          contentType: 'show',
          contentId: showId,
          source: 'show_detail',
        );
      } else {
        await ShowService.addToWatchlist(user.id, showId);
        await AppReviewService.recordMovieInteraction(user.id,
            hasCompletedSetup: user.completedSetup,
            eventId: 'watchlist:show:$showId');
        await analytics.watchlistAdded(
          contentType: 'show',
          contentId: showId,
          source: 'show_detail',
        );
      }
      if (!context.mounted || !mounted) return;
      HapticFeedback.lightImpact();
      _data.change(() {
        _data.inWatchlist = nextInWatchlist;
        _data.updatingAction = null;
      });
      context.read<AuthProvider>()
        ..updateUserList(
          showWatchlist: _data.updatedShowIdList(
            user.showWatchlist,
            showId,
            nextInWatchlist,
          ),
        )
        ..markChanged(ActivityArea.watchlist);
      _tasteReady();
      final savedState = _data.inWatchlist;
      ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
        type: FlixieToastType.success,
        content: Text(savedState
            ? (GuestAccess.bookmarkSetupPath != null
                ? '${_data.show?.name ?? 'Title'} is on your watchlist'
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
                      if (mounted &&
                          _data.updatingAction == null &&
                          _data.inWatchlist == savedState) {
                        toggleWatchlist(offerUndo: false);
                      }
                    })
                : null,
      ));
    } catch (e) {
      if (!context.mounted || !mounted) return;
      _data.change(() => _data.updatingAction = null);
      ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
        type: FlixieToastType.error,
        content: const Text('Couldn’t update your watchlist'),
        action: SnackBarAction(
            label: 'Retry',
            onPressed: () {
              if (mounted && _data.updatingAction == null) toggleWatchlist();
            }),
      ));
    }
  }

  Future<void> toggleFavorite({bool offerUndo = true}) async {
    if (!await GuestAccess.require(context,
        title: context.l10n.saveYourFavourites,
        path: '/shows/${_data.showId}',
        mediaTitle: _data.show?.name,
        mediaPoster: _data.show?.posterPath,
        intent: 'favorite')) {
      return;
    }
    if (!context.mounted) return;
    if (_data.updatingAction != null || !context.mounted || !mounted) return;
    final user = context.read<AuthProvider>().dbUser;
    final analytics = context.read<AnalyticsController>();
    final showId = _data.show?.id;
    if (!mounted || user == null || showId == null) return;

    final activeFavouriteCount = (user.favoriteShows ?? const <dynamic>[])
        .where(isActiveFavouriteShow)
        .length;
    if (!_data.isFavorite && activeFavouriteCount >= maxFavouriteShows) {
      showFavouriteLimitPrompt(
        context,
        type: FavouriteLimitType.show,
        onSpaceMade: toggleFavorite,
      );
      return;
    }

    _data.change(() => _data.updatingAction = ShowDetailAction.favorite);
    try {
      final nextIsFavorite = !_data.isFavorite;
      Map<String, dynamic>? addedFavorite;
      if (_data.isFavorite) {
        await ShowService.removeFromFavourites(user.id, showId);
        await analytics.showUnfavourited();
      } else {
        addedFavorite = await ShowService.addToFavourites(user.id, showId);
        await analytics.showFavourited();
      }
      if (!context.mounted || !mounted) return;
      HapticFeedback.lightImpact();
      _data.change(() {
        _data.isFavorite = nextIsFavorite;
        _data.updatingAction = null;
      });
      context.read<AuthProvider>()
        ..updateUserList(
          favoriteShows: nextIsFavorite && addedFavorite != null
              ? <dynamic>[
                  ...(user.favoriteShows ?? const <dynamic>[]).where(
                      (item) => !_data.dynamicShowIdMatches(item, showId)),
                  addedFavorite,
                ]
              : _data.updatedShowIdList(
                  user.favoriteShows,
                  showId,
                  nextIsFavorite,
                ),
        )
        ..markChanged(ActivityArea.recommendations);
      _tasteReady();
      final savedState = _data.isFavorite;
      ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
        type: FlixieToastType.success,
        content: Text(savedState
            ? context.l10n.addedToFavourites
            : context.l10n.removedFromFavourites),
        action: savedState
            ? SnackBarAction(
                label: 'Rank',
                onPressed: () {
                  if (context.mounted && mounted) {
                    showFavouriteRankingSheet(context, shows: true);
                  }
                })
            : offerUndo
                ? SnackBarAction(
                    label: 'Undo',
                    onPressed: () {
                      if (mounted &&
                          _data.updatingAction == null &&
                          _data.isFavorite == savedState) {
                        toggleFavorite(offerUndo: false);
                      }
                    })
                : null,
      ));
    } catch (error) {
      if (!context.mounted || !mounted) return;
      _data.change(() => _data.updatingAction = null);
      if (isFavouriteLimitError(error)) {
        showFavouriteLimitPrompt(
          context,
          type: FavouriteLimitType.show,
          onSpaceMade: toggleFavorite,
        );
      } else {
        ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
          type: FlixieToastType.error,
          content: Text(context.l10n.couldnTUpdateYourFavourites),
          action: SnackBarAction(
              label: 'Retry',
              onPressed: () {
                if (mounted && _data.updatingAction == null) toggleFavorite();
              }),
        ));
      }
    }
  }

  Future<void> showAddToListSheet() async {
    if (!await GuestAccess.require(context,
        title: 'Build your lists',
        path: '/shows/${_data.showId}',
        intent: 'list')) {
      return;
    }
    if (!context.mounted) return;
    if (!context.mounted || !mounted) return;
    final userId = context.read<AuthProvider>().dbUser?.id;
    final show = _data.show;
    if (!mounted || userId == null || show == null) return;

    final changed = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddShowToListSheet(
        showId: show.id,
        showTitle: show.name,
        showPosterPath: show.posterPath,
        firstAirDate: show.firstAirDate,
        ratingLabel: show.voteAverage != null
            ? '★ ${show.voteAverage!.toStringAsFixed(1)}'
            : null,
      ),
    );
    if (changed == true && context.mounted && mounted) {
      await _data.loadListsContainingShow(userId, show.id);
    }
  }

  Future<void> openEpisodeCatchUp([TvEpisode? target]) async {
    final show = _data.show, viewer = _viewer;
    if (!mounted ||
        viewer == null ||
        show == null ||
        !show.supportsEpisodeCatchUp ||
        _data.progressBusy) {
      return;
    }
    final catalogue = EpisodeCatchUp(show);
    final lazy = show.seasons.any((s) => s.episodesPending);
    TvShow? reviewed = show;
    if (!lazy &&
        (catalogue.bySeason.isEmpty ||
            (target != null && catalogue.through(target.id) == null))) {
      _showSnack(
          'Episode dates or details are missing. Try refreshing the show.',
          type: FlixieToastType.warning);
      return;
    }
    final range = await showFlixiePromptSheet<EpisodeRange>(
        context: context,
        maxHeightFraction: .87,
        maxWidth: 540,
        builder: (_) => AccountPromptGuard(
            owner: viewer,
            child: EpisodeCatchUpSheet(
                catalogue: catalogue,
                availableSeasons: lazy
                    ? [
                        for (final s in show.seasons)
                          if (s.seasonNumber > 0) s.seasonNumber
                      ]
                    : null,
                prepare: !lazy
                    ? null
                    : (number, active) async {
                        final result = await _data.prepareCatchUp(
                            number, () => mounted && active());
                        if (result != null && active()) reviewed = _data.show;
                        return result;
                      },
                initialSeason:
                    target?.seasonNumber ?? _data.selectedSeasonNumber ?? 1,
                initialEpisodeId: target?.id)));
    if (!mounted || range == null) return;
    if (!identical(_data.show, reviewed) || _data.progressBusy) {
      _showSnack('Progress changed. Review the episodes again.',
          type: FlixieToastType.warning);
      return;
    }
    await _saveRange(range);
  }

  Future<void> _saveRange(EpisodeRange range,
      {EpisodeCatchUpReceipt? undo}) async {
    if (!mounted) return;
    try {
      final result = await _data.saveRange(range, undo: undo);
      if (!context.mounted || !mounted || result == null) return;
      final count = result.episodeIds.length;
      final partial = undo != null && count != undo.episodeIds.length;
      final next = range.next;
      final following = next == null
          ? ''
          : '\nUp next · S${next.seasonNumber} E${next.episodeNumber}';
      final message = undo == null
          ? '$count ${count == 1 ? 'episode' : 'episodes'} marked watched$following'
          : partial
              ? 'Restored $count. Later edits were kept.'
              : 'Episode progress restored';
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
          content: Text(message),
          type: partial ? FlixieToastType.warning : FlixieToastType.success,
          duration: const Duration(seconds: 10),
          action: undo == null
              ? SnackBarAction(
                  label: 'Undo',
                  onPressed: () => _saveRange(range, undo: result))
              : null));
    } catch (error) {
      if (!mounted) return;
      _showSnack(
          error is ApiException && error.statusCode == 409
              ? 'Progress changed. Review the episodes again.'
              : 'Couldn’t confirm progress. Check your episodes and try again.',
          type: FlixieToastType.error);
    }
  }

  Future<void> setSeasonWatched(TvSeason season, bool watched) async {
    if (!await GuestAccess.require(context,
        title: 'Keep track of what you watch',
        path: '/shows/${_data.showId}',
        mediaTitle: _data.show?.name,
        mediaPoster: _data.show?.posterPath,
        intent: watched ? 'season' : null,
        selectedSeasonNumber: season.seasonNumber)) {
      return;
    }
    if (!context.mounted) return;
    if (!context.mounted || !mounted) return;
    final userId = context.read<AuthProvider>().dbUser?.id;
    final show = _data.show;
    if (userId == null ||
        show == null ||
        _data.updatingSeasonNumbers.contains(season.seasonNumber) ||
        show
            .episodesForSeason(season.seasonNumber)
            .any((e) => _data.updatingEpisodeIds.contains(e.id))) {
      return;
    }
    final changes = show
        .episodesForSeason(season.seasonNumber)
        .where((episode) =>
            TvShowEpisodeProgress(show).isReleased(episode) &&
            episode.watched != watched)
        .toList();
    if (changes.isEmpty) return;
    final confirmed = await showFlixiePromptSheet<bool>(
      context: context,
      builder: (context) => FlixiePromptSheetContent(
        title:
            Text(watched ? 'Mark season watched?' : 'Mark season unwatched?'),
        content: Text(
            '${changes.length} released episodes will be marked ${watched ? 'watched' : 'unwatched'}. Upcoming episodes stay unchanged.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(watched ? 'Mark watched' : 'Mark unwatched')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted || !mounted) return;
    await applySeasonProgress(
        userId, show.id, season.seasonNumber, changes, watched);
  }

  Future<void> catchUpToEpisode(TvEpisode selected,
      {required bool includeSelected}) async {
    if (!mounted) return;
    if (!await GuestAccess.require(context,
        title: 'Keep track of what you watch',
        path: '/shows/${_data.showId}')) {
      return;
    }
    if (!mounted) return;
    final show = _data.show;
    final userId = _data.auth.dbUser?.id;
    if (show == null || userId == null) return;
    final progress = TvShowEpisodeProgress(show);
    final changes = show
        .episodesForSeason(selected.seasonNumber)
        .where((e) =>
            !e.watched &&
            progress.isReleased(e) &&
            (e.episodeNumber < selected.episodeNumber ||
                (includeSelected && e.episodeNumber == selected.episodeNumber)))
        .toList();
    if (changes.isEmpty) return;
    await applySeasonProgress(
        userId, show.id, selected.seasonNumber, changes, true,
        recordWatchDate: false);
  }

  Future<void> applySeasonProgress(String userId, int showId, int seasonNumber,
      List<TvEpisode> episodes, bool watched,
      {bool undo = false,
      bool recordWatchDate = true,
      String? undoRevision}) async {
    if (!mounted ||
        _data.updatingRange ||
        _data.updatingSeasonNumbers.contains(seasonNumber)) {
      return;
    }
    _data.clearTickUndo();
    if (episodes.any((e) => _data.updatingEpisodeIds.contains(e.id))) return;
    _data.change(() => _data.updatingSeasonNumbers.add(seasonNumber));
    final analytics = context.read<AnalyticsController?>();
    final before = _data.show!;
    final auth = _data.auth;
    final applied = <TvEpisode>[];
    final watchDate =
        watched && !undo && recordWatchDate ? DateTime.now() : null;
    String? revision;
    final batch = undoRevision != null ||
        (!undo && EpisodeBatchService.supported(before, episodes));
    if (batch) {
      try {
        final receipt = await EpisodeBatchService.save(userId, showId, episodes,
            watched: watched, watchedAt: watchDate, undoRevision: undoRevision);
        revision = receipt.revision;
        applied
            .addAll(episodes.where((e) => receipt.episodeIds.contains(e.id)));
      } catch (error) {
        if (auth.dbUser?.id == userId) {
          auth.markChanged(ActivityArea.showProgress);
        }
        if (!mounted) return;
        _data.change(() => _data.updatingSeasonNumbers.remove(seasonNumber));
        _showSnack(
            error is ApiException && error.statusCode == 409
                ? 'Progress changed. Review the episodes again.'
                : 'Couldn’t confirm progress. Check your episodes and try again.',
            type: FlixieToastType.error);
        await _data.retrySection('episodes');
        return;
      }
    } else {
      for (final episode in episodes) {
        if (!context.mounted || !mounted) break;
        try {
          await ShowService.updateEpisodeProgress(
            userId: userId,
            showId: showId,
            episodeId: episode.id,
            watched: watched,
            recordWatchDate: undo ? episode.watchedAt != null : recordWatchDate,
            watchedAt: watched
                ? (undo ? episode.watchedAt : watchDate)
                    ?.toUtc()
                    .toIso8601String()
                : null,
          );
          applied.add(episode);
        } catch (_) {
          // Older servers can confirm only a subset.
        }
      }
    }
    if (mounted && watched && !undo) {
      for (final episode in applied.where((e) => !e.watched)) {
        unawaited(analytics?.episodeWatched(
                showId: showId,
                episodeId: episode.id,
                seasonNumber: episode.seasonNumber) ??
            Future<void>.value());
      }
    }
    final confirmed = (mounted ? _data.show! : before).withEpisodeProgress({
      for (final episode in applied)
        episode.id: episode.withWatched(
            watched, watched ? (undo ? episode.watchedAt : watchDate) : null),
    });
    if (mounted) {
      _data.change(() {
        _data.show = confirmed;
        _data.updatingSeasonNumbers.remove(seasonNumber);
      });
      if (applied.isNotEmpty) _data.loadNextAfterProgress();
    }
    if (applied.isNotEmpty) {
      await SeasonRatingReminderStore.shared.observe(userId, before, confirmed,
          allowNew: watched && !undo && applied.length == episodes.length,
          isCurrent: () => auth.dbUser?.id == userId);
    }
    if (auth.dbUser?.id == userId) auth.markChanged(ActivityArea.showProgress);
    if (!context.mounted || !mounted) return;
    _tasteReady();
    final failed = episodes.length - applied.length;
    if (batch && undo && failed > 0) {
      _showSnack('Restored ${applied.length}. Later edits were kept.',
          type: FlixieToastType.warning);
      await _data.retrySection('episodes');
      return;
    }
    if (applied.isEmpty) {
      _showSnack('Unable to update season progress',
          type: FlixieToastType.error);
      return;
    }
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
      type: failed > 0 ? FlixieToastType.warning : FlixieToastType.success,
      content: Text(failed > 0
          ? '${applied.length} episodes updated. $failed could not be saved.'
          : undo
              ? 'Episode watched states restored'
              : '${applied.length} episodes marked ${watched ? 'watched' : 'unwatched'}'),
      action: undo
          ? null
          : SnackBarAction(
              label: 'Undo',
              onPressed: () {
                applySeasonProgress(
                    userId, showId, seasonNumber, applied, !watched,
                    undo: true, undoRevision: revision);
              }),
    ));
  }

  Future<void> setEpisodeWatched(TvEpisode episode, bool watched,
      {bool undo = false, bool inlineUndo = false}) async {
    if (!mounted || _data.updatingRange) return;
    if (!await GuestAccess.require(context,
        title: 'Keep track of what you watch',
        path: '/shows/${_data.showId}',
        mediaTitle: _data.show?.name,
        mediaPoster: _data.show?.posterPath,
        intent: watched ? 'episode' : null,
        selectedEpisodeId: episode.id,
        selectedSeasonNumber: episode.seasonNumber,
        selectedEpisodeNumber: episode.episodeNumber,
        selectedEpisodeTitle: episode.name)) {
      return;
    }
    if (!context.mounted) return;
    if (!context.mounted || !mounted) return;
    final userId = context.read<AuthProvider>().dbUser?.id;
    final showId = _data.show?.id;
    if (!mounted ||
        userId == null ||
        showId == null ||
        _data.updatingRange ||
        _data.updatingEpisodeIds.contains(episode.id) ||
        _data.updatingSeasonNumbers.contains(episode.seasonNumber)) {
      return;
    }

    if (inlineUndo) ScaffoldMessenger.of(context).clearSnackBars();
    _data.clearTickUndo();
    _data.change(() => _data.updatingEpisodeIds.add(episode.id));
    final before = _data.show!;
    final auth = _data.auth;
    try {
      await ShowService.updateEpisodeProgress(
        userId: userId,
        showId: showId,
        episodeId: episode.id,
        watched: watched,
        recordWatchDate: !undo || episode.watchedAt != null,
        watchedAt: watched
            ? (undo ? episode.watchedAt : DateTime.now())
                ?.toUtc()
                .toIso8601String()
            : null,
      );
      // Merge acknowledged writes before optional reminder storage. Concurrent
      // episode saves must see each other's progress when detecting completion.
      final confirmed = (mounted ? _data.show! : before).withEpisodeProgress({
        episode.id: episode.withWatched(watched,
            watched ? (undo ? episode.watchedAt : DateTime.now()) : null)
      });
      if (mounted) {
        _data.change(() => _data.show = confirmed);
        _data.loadNextAfterProgress();
      }
      await SeasonRatingReminderStore.shared.observe(userId, before, confirmed,
          allowNew: watched && !undo,
          isCurrent: () => auth.dbUser?.id == userId);
      if (!context.mounted || !mounted) return;
      if (watched && !undo && !episode.watched) {
        unawaited(context.read<AnalyticsController?>()?.episodeWatched(
                showId: showId,
                episodeId: episode.id,
                seasonNumber: episode.seasonNumber) ??
            Future<void>.value());
      }
      HapticFeedback.selectionClick();
      context.read<AuthProvider>().markChanged(ActivityArea.showProgress);
      _tasteReady();
      if (inlineUndo &&
          !undo &&
          _data.selectedSeasonNumber == episode.seasonNumber) {
        _data.offerTickUndo(() =>
            setEpisodeWatched(episode, !watched, undo: true, inlineUndo: true));
        return;
      }
      if (inlineUndo && undo) return;
      if (context.mounted && mounted) {
        ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
          type: FlixieToastType.success,
          content: Text(
              watched ? 'Episode marked watched' : 'Episode marked unwatched'),
          action: undo
              ? null
              : SnackBarAction(
                  label: 'Undo',
                  onPressed: () =>
                      setEpisodeWatched(episode, !watched, undo: true)),
        ));
      }
    } catch (_) {
      if (context.mounted && mounted) {
        _showSnack('Unable to update episode progress',
            type: FlixieToastType.error);
      }
    } finally {
      if (context.mounted && mounted) {
        _data.change(() => _data.updatingEpisodeIds.remove(episode.id));
      }
    }
  }

  void _showSnack(String message,
      {FlixieToastType type = FlixieToastType.success}) {
    ScaffoldMessenger.of(context)
        .showFlixieToast(FlixieToast(type: type, content: Text(message)));
  }

  Future<void> setUserRating(int rating,
      {bool offerUndo = true, String? recommendation}) async {
    if (!mounted || _data.isRatingLoading) return;
    final previousRating = _data.userRating;
    final previousRecommendation = _data.userRecommendation;
    if (!context.mounted || !mounted) return;
    final user = context.read<AuthProvider>().dbUser;
    final analytics = context.read<AnalyticsController>();
    final showId = _data.show?.id;
    if (!mounted || user == null || showId == null) return;

    _data.change(() => _data.isRatingLoading = true);
    try {
      final response = await ShowService.addShowRating(showId, user.id, rating,
          recommendation: recommendation);
      await analytics.ratingAdded(
        contentType: 'show',
        contentId: showId,
        source: 'show_detail',
        recommendationChoice: recommendation,
      );
      final updatedVoteAverage = _parseDouble(response['voteAverage']);
      final updatedVoteCount = _parseInt(response['voteCount']);
      if (!context.mounted || !mounted) return;
      HapticFeedback.lightImpact();
      _data.change(() {
        _data.userRating = rating;
        _data.userRecommendation = recommendation;
        if (updatedVoteAverage != null ||
            updatedVoteCount != null ||
            response.containsKey('flixieRatingCount')) {
          final current = _data.show!;
          _data.show = TvShow(
            id: current.id,
            name: current.name,
            firstAirDate: current.firstAirDate,
            lastAirDate: current.lastAirDate,
            overview: current.overview,
            posterPath: current.posterPath,
            backdropPath: current.backdropPath,
            popularity: current.popularity,
            voteAverage: updatedVoteAverage ?? current.voteAverage,
            tmdbRating:
                _parseDouble(response['tmdbRating']) ?? current.tmdbRating,
            imdbRating: current.imdbRating,
            imdbRatingLabel: current.imdbRatingLabel,
            rottenTomatoRatingLabel: current.rottenTomatoRatingLabel,
            metascoreRatingLabel: current.metascoreRatingLabel,
            flixieScore:
                _parseDouble(response['flixieScore']) ?? current.flixieScore,
            flixieRatingCount: _parseInt(response['flixieRatingCount']) ??
                current.flixieRatingCount,
            tmdbVoteCount:
                _parseInt(response['tmdbVoteCount']) ?? current.tmdbVoteCount,
            friendRating: current.friendRating,
            friendRecommendPercent: current.friendRecommendPercent,
            voteCount: updatedVoteCount ?? current.voteCount,
            numberOfSeasons: current.numberOfSeasons,
            numberOfEpisodes: current.numberOfEpisodes,
            tagline: current.tagline,
            status: current.status,
            originalLanguage: current.originalLanguage,
            originCountry: current.originCountry,
            genres: current.genres,
            networks: current.networks,
            createdBy: current.createdBy,
            supportsEpisodeBatch: current.supportsEpisodeBatch,
            seasons: current.seasons,
            episodes: current.episodes,
            cast: current.cast,
            crew: current.crew,
            similarShows: current.similarShows,
            friendActivity: current.friendActivity,
            friendSummary: current.friendSummary,
            watchProviders: current.watchProviders,
            watchedEpisodeCount: current.watchedEpisodeCount,
            supportsEpisodeCatchUp: current.supportsEpisodeCatchUp,
            episodeMetadataUnavailable: current.episodeMetadataUnavailable,
            episodeRuntime: current.episodeRuntime,
          );
        }
        _data.isRatingLoading = false;
      });
      if (offerUndo && previousRating == null) {
        promptShareCard(
            context,
            ShareCardData.rating(
              mediaType: ShareCardMediaType.show,
              mediaId: showId,
              title: _data.show!.name,
              posterPath: _data.show!.posterPath,
              user: user,
              rating: rating,
              neutralRecommendation: recommendation == 'neutral',
              recommended: recommendation == 'recommend'
                  ? true
                  : recommendation == 'avoid'
                      ? false
                      : null,
            ));
        return;
      }
      ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
        type: FlixieToastType.success,
        content: const Text('Rating saved'),
        action: offerUndo && previousRating != null
            ? SnackBarAction(
                label: 'Undo',
                onPressed: () {
                  if (mounted &&
                      !_data.isRatingLoading &&
                      _data.userRating == rating) {
                    setUserRating(previousRating,
                        offerUndo: false,
                        recommendation: previousRecommendation);
                  }
                })
            : null,
      ));
    } catch (_) {
      if (!context.mounted || !mounted) return;
      _data.change(() => _data.isRatingLoading = false);
      ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
        type: FlixieToastType.error,
        content: const Text('Couldn’t save your rating'),
        action: SnackBarAction(
            label: 'Retry',
            onPressed: () {
              if (mounted && !_data.isRatingLoading) {
                setUserRating(rating, recommendation: recommendation);
              }
            }),
      ));
    }
  }

  void showRatingSheet() async {
    if (!await GuestAccess.require(context,
        title: 'Rate this show',
        path: '/shows/${_data.showId}',
        mediaTitle: _data.show?.name,
        mediaPoster: _data.show?.posterPath,
        intent: 'rate')) {
      return;
    }
    if (!context.mounted) return;
    if (!context.mounted || !mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) => ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * .85),
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: TitleRatingEditor(
                  title: 'Rate this show',
                  subtitle: 'Your rating for the overall series',
                  mediaTitle: _data.show?.name,
                  posterPath: _data.show?.posterPath,
                  metadata: [
                    if ((_data.show?.firstAirDate ?? '').length >= 4)
                      '${_data.show!.firstAirDate!.substring(0, 4)}${(_data.show?.lastAirDate ?? '').length >= 4 ? '–${_data.show!.lastAirDate!.substring(0, 4)}' : ''}',
                    if (_data.show?.numberOfSeasons != null)
                      '${_data.show!.numberOfSeasons} seasons',
                  ].join(' · '),
                  onClose: () => Navigator.pop(sheetContext),
                  initialRating: _data.userRating,
                  initialRecommendation: _data.userRecommendation,
                  onSave: (rating, recommendation) async {
                    Navigator.pop(sheetContext);
                    await setUserRating(rating, recommendation: recommendation);
                  }))),
    );
  }

  Future<void> showWriteReviewSheet() async {
    if (!await GuestAccess.require(context,
        title: 'Share your thoughts',
        message:
            'Create an account to write your review and discuss it with other film fans.',
        path: '/shows/${_data.showId}',
        mediaTitle: _data.show?.name,
        mediaPoster: _data.show?.posterPath,
        intent: 'review')) {
      return;
    }
    if (!context.mounted) return;
    if (!context.mounted || !mounted) return;
    final user = context.read<AuthProvider>().dbUser;
    final show = _data.show;
    if (!mounted || user == null || show == null) return;
    await showModalBottomSheet<Review>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WriteReviewSheet(
        showId: show.id,
        mediaTitle: show.name,
        mediaPoster: show.posterPath,
        userId: user.id,
        initialRating: _data.userRating?.toDouble(),
        onSubmitted: (review) {
          if (!context.mounted || !mounted) return;
          _data.addReview(review);
          if (_data.friendSummary?.reviewCount != null &&
              !_data.loadedDetails.contains('reviews')) {
            unawaited(_data.retrySection('friend activity'));
          }
          final auth = context.read<AuthProvider>();
          auth.invalidateCachedReviews();
          auth.markChanged(ActivityArea.recommendations);
          _tasteReady();
        },
      ),
    );
  }

  double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
