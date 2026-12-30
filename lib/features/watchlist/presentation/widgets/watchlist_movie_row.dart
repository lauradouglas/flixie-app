import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import '../controllers/watch_soon_controller.dart';
import 'watchlist_artwork.dart';
import 'watch_soon_button.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/features/saved_for_us/presentation/widgets/save_for_us_sheet.dart';
import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/recommended_by.dart';
import 'package:flixie_app/l10n/localization.dart';
import 'package:flutter/material.dart';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/watchlist/domain/release_status.dart';
import 'package:flixie_app/models/friend_recommendation.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

import 'watchlist_friends_viewing.dart';
import 'watchlist_providers_inline.dart';

class WatchlistMovieRow extends StatelessWidget {
  final bool compact, cinema;
  final bool isShow, isLoadingFriends, friendsFailed, providersFailed;
  final String region;
  final String? metadataOverride;
  final VoidCallback? onRetryFriends, onRetryProviders, onEditPreferences;
  final WatchlistMovie watchlistItem;
  final bool isWatched;
  final List<WatchProvider> availableProviders;
  final Set<int> userWatchProviderIds;
  final Set<String> userWatchProviderMatchKeys;
  final bool canWatchNow;
  final bool isLoadingProviders;
  final List<FriendRecommendationItem> recommendations;
  final VoidCallback onTap;
  final VoidCallback onMarkAsWatched;
  final VoidCallback? onAddToFavourites;
  final VoidCallback? onAddToList;
  final VoidCallback? onRequestToWatch;
  final VoidCallback onRemove;

  const WatchlistMovieRow({
    super.key,
    this.isShow = false,
    this.compact = false,
    this.cinema = false,
    this.isLoadingFriends = false,
    this.friendsFailed = false,
    this.providersFailed = false,
    this.region = 'GB',
    this.metadataOverride,
    this.onRetryFriends,
    this.onRetryProviders,
    this.onEditPreferences,
    required this.watchlistItem,
    required this.isWatched,
    this.availableProviders = const <WatchProvider>[],
    this.userWatchProviderIds = const <int>{},
    this.userWatchProviderMatchKeys = const <String>{},
    this.canWatchNow = false,
    this.isLoadingProviders = false,
    this.recommendations = const [],
    required this.onTap,
    required this.onMarkAsWatched,
    this.onAddToFavourites,
    this.onAddToList,
    this.onRequestToWatch,
    required this.onRemove,
  });

  static String _formatDate(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  Future<void> _actions(
      BuildContext context, WatchlistMovieDetails movie) async {
    final owner = context.read<AuthProvider?>()?.dbUser?.id;
    final shared = context.read<SavedForUsController?>()?.owner != null;
    final soon = context.read<WatchSoonController?>();
    final options = <(String, IconData, String)>[
      ('details', Icons.info_outline, 'Title details'),
      (
        'watched',
        Icons.check_circle_outline,
        isShow ? 'Manage episodes & watched status' : 'Mark as Watched'
      ),
      if (!isShow || onAddToFavourites != null)
        ('favourite', Icons.favorite_border, context.l10n.addToFavourites2),
      if (!isShow || onAddToList != null)
        ('list', Icons.playlist_add, 'Add to list'),
      if (shared) ('save_for_us', Icons.bookmarks_outlined, 'Save this for us'),
      if (!isShow || onRequestToWatch != null)
        ('request_watch', Icons.people_outline, 'Invite friends'),
      ('remove', Icons.bookmark_remove_outlined, 'Remove'),
    ];
    final added = _formatDate(watchlistItem.createdAt);
    final value = await showFlixiePromptSheet<String>(
        context: context,
        maxWidth: 520,
        maxHeightFraction: .88,
        builder: (sheet) {
          final content =
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(movie.title, style: Theme.of(context).textTheme.titleLarge),
            if (added.isNotEmpty)
              Text('Added $added',
                  style: Theme.of(context).textTheme.bodySmall),
            if (!isShow && soon != null)
              Align(
                  alignment: Alignment.centerLeft,
                  child: WatchSoonButton(movie: movie, closeOnSave: true)),
            for (final (index, option) in options.indexed) ...[
              if (index != 0) const Divider(height: 1),
              ListTile(
                  contentPadding: EdgeInsets.zero,
                  minTileHeight: 48,
                  textColor:
                      option.$1 == 'remove' ? context.colors.danger : null,
                  leading: Icon(option.$2,
                      size: 21,
                      color: option.$1 == 'remove'
                          ? context.colors.danger
                          : context.colors.primaryText),
                  title: Text(option.$3),
                  onTap: () => Navigator.pop(sheet, option.$1)),
            ]
          ]);
          return owner == null
              ? content
              : AccountPromptGuard(owner: owner, child: content);
        });
    if (!context.mounted ||
        owner != context.read<AuthProvider?>()?.dbUser?.id) {
      return;
    }
    switch (value) {
      case 'details':
        onTap();
      case 'watched':
        onMarkAsWatched();
      case 'favourite':
        onAddToFavourites?.call();
      case 'list':
        onAddToList?.call();
      case 'request_watch':
        onRequestToWatch?.call();
      case 'save_for_us':
        showSaveForUs(
            context,
            MovieShort(
                id: movie.id,
                name: movie.title,
                poster: movie.posterPath,
                releaseDate: movie.releaseDate,
                mediaType: isShow ? 'show' : 'movie'));
      case 'remove':
        onRemove();
    }
  }

  @override
  Widget build(BuildContext context) {
    final movie = watchlistItem.movie;
    if (movie == null) return const SizedBox.shrink();
    final pinned = context.select<WatchSoonController?, bool>(
        (state) => !isShow && state?.contains(movie.id) == true);
    final upcoming =
        releaseStatus(movie.releaseDate) == ReleaseStatus.comingSoon;
    final metadata = metadataOverride ??
        [
          if (movie.releaseDate?.isNotEmpty == true)
            movie.releaseDate!.split('-').first,
          if (movie.genres.isNotEmpty) movie.genres.first,
          if ((movie.runtime ?? 0) > 0) watchTime(movie.runtime!),
          if (isWatched) 'Watched'
        ].join(' · ');
    final poster = Semantics(
        label: '${movie.title} poster',
        image: true,
        button: true,
        onTap: onTap,
        child: ExcludeSemantics(
            child: InkWell(
                onTap: onTap,
                child: WatchlistArtwork(path: movie.posterPath, width: 68))));
    final menu = Semantics(
        label: 'Actions for ${movie.title}',
        button: true,
        child: IconButton(
            tooltip: 'More actions',
            onPressed: () => _actions(context, movie),
            icon: Icon(Icons.more_horiz_rounded, color: context.colors.light)));
    final providers = WatchlistProvidersInline(
        providers: availableProviders,
        userWatchProviderIds: userWatchProviderIds,
        userWatchProviderMatchKeys: userWatchProviderMatchKeys,
        isLoading: isLoadingProviders,
        failed: providersFailed,
        summary: compact,
        cinema: cinema,
        region: region,
        onRetry: onRetryProviders,
        onEditPreferences: onEditPreferences);
    final details = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          if (pinned) ...[
                            Icon(Icons.push_pin_outlined,
                                size: 16,
                                color: context.colors.primaryText,
                                semanticLabel: 'Watching soon'),
                            const SizedBox(width: 4)
                          ],
                          Expanded(
                              child: Text(movie.title,
                                  style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -.4,
                                      color: context.colors.textPrimary))),
                        ]),
                        const SizedBox(height: 4),
                        WatchlistMetadata(
                            id: movie.id,
                            show: isShow,
                            label: metadata,
                            rating: movie.voteAverage),
                        if (upcoming) ...[
                          Text('Coming soon',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: context.colors.primaryText,
                                  fontSize: 13)),
                          Text('Releases ${_formatDate(movie.releaseDate)}',
                              style: TextStyle(
                                  color: context.colors.light, fontSize: 13))
                        ],
                      ]))),
          if (compact && !upcoming) providers,
        ]);
    return Material(
        color: Colors.transparent,
        child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 13),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              LayoutBuilder(builder: (context, box) {
                final stack =
                    box.maxWidth < MediaQuery.textScalerOf(context).scale(200);
                if (stack) {
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [poster, menu]),
                        const SizedBox(height: 8),
                        details
                      ]);
                }
                return Row(children: [
                  poster,
                  const SizedBox(width: 14),
                  Expanded(child: details),
                  menu
                ]);
              }),
              RecommendedBy(titleId: movie.id, isShow: isShow),
              if (!compact ||
                  friendsFailed ||
                  recommendations.any((f) => f.watched))
                WatchlistFriendsViewing(
                    movieId: movie.id,
                    friends: recommendations,
                    title: movie.title,
                    isShow: isShow,
                    loading: isLoadingFriends,
                    failed: friendsFailed,
                    onRetry: onRetryFriends),
              if (!compact) providers,
            ])));
  }
}
