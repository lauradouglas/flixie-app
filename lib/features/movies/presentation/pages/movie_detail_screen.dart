import '../widgets/movie_watchlist_actions.dart';
import 'package:flixie_app/features/flixie_picks/data/flixie_picks_catalog.dart';
import 'package:flixie_app/features/flixie_picks/presentation/widgets/title_picks_section.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../rewatch_reflection_flow.dart';
import '../widgets/regional_title_info.dart';
import '../widgets/title_videos_section.dart';
import 'package:flixie_app/l10n/localization.dart';
import '../widgets/genre_chip.dart';
import 'package:flixie_app/core/utils/genre_catalogue.dart';
import '../widgets/rating_score_info_sheet.dart';
import '../widgets/guest_movie_conversion.dart';
import '../../../settings/presentation/widgets/watch_providers_sheet.dart';
import '../widgets/on_detail_visible.dart';
import 'package:flixie_app/features/movies/presentation/widgets/review_count_label.dart';
import 'package:flixie_app/core/widgets/flixie_adaptive_content.dart';
import '../widgets/movie_detail_loading_sections.dart';
import 'package:flixie_app/features/movies/presentation/widgets/media_synopsis.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import '../controllers/movie_detail_controller.dart';
import '../movie_detail_action_flow.dart';
export '../controllers/movie_detail_controller.dart' show ListUpdateType;
import '../widgets/movie_friends_section.dart';
export '../widgets/movie_friends_section.dart' show FriendActivityTab;
import '../widgets/movie_detail_hero.dart';
import '../widgets/movie_detail_hero_tokens.dart';
import '../widgets/movie_watch_actions.dart';
import '../widgets/movie_watch_history_section.dart';
import '../widgets/movie_photos_section.dart';
import '../widgets/movie_trailers_section.dart';
import '../widgets/movie_watch_providers_section.dart';
export '../widgets/movie_watch_providers_section.dart' show WatchProviderTab;
import 'package:flixie_app/features/movies/models/title_cast.dart';
import 'package:flixie_app/core/widgets/flixie_back_button.dart';
import 'package:flixie_app/core/widgets/flixie_section_header.dart';
import 'package:flixie_app/features/collections/movie_collection_card.dart';
import 'package:flixie_app/features/movies/presentation/widgets/media_detail_action.dart';
import 'package:flixie_app/features/sharing/presentation/media_chat_share.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/recommend_title_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_social_opinions.dart';
import 'package:flixie_app/features/settings/presentation/pages/settings_screen.dart'
    show showSettingsEditDetailsSheet;
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/features/movies/presentation/widgets/cast_card.dart';
import 'package:flixie_app/features/movies/presentation/widgets/external_links_section.dart';
import 'package:flixie_app/features/movies/presentation/widgets/film_info_card.dart';
import 'package:flixie_app/features/movies/presentation/widgets/media_reviews_section.dart';
import 'package:flixie_app/features/movies/presentation/widgets/similar_card.dart';
import 'package:flixie_app/features/movies/presentation/widgets/media_lists_section.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_request_sheet.dart';
import '../detail_view_analytics.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:flixie_app/core/analytics/recommendation_attribution.dart';

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------

class MovieDetailScreen extends StatefulWidget {
  const MovieDetailScreen({
    super.key,
    required this.movieId,
    this.fromMovieMatch = false,
    this.source = DetailSource.unknown,
    this.initialTitle,
    this.initialPoster,
    this.recommendation,
  });

  final String movieId;
  final bool fromMovieMatch;
  final DetailSource source;
  final String? initialTitle;
  final String? initialPoster;
  final RecommendationAttribution? recommendation;

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

enum MovieDetailTab { overview, reviews, activity, details }

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  late final MovieDetailController _data;
  PendingCatalogueOpen? _view;
  MovieDetailTab _movieDetailTab = MovieDetailTab.overview;
  bool _showFullSynopsis = false;
  final _watchHistoryKey = GlobalKey();
  MovieDetailActionFlow get _actionFlow => MovieDetailActionFlow(
      context: context, data: _data, recommendation: widget.recommendation);

  // ---- Data loading ---------------------------------------------------------

  @override
  void initState() {
    super.initState();
    final id = int.tryParse(widget.movieId);
    _beginView();
    _data = MovieDetailController(
        auth: context.read<AuthProvider>(),
        service: context.read<MovieService>())
      ..addListener(_sectionsChanged);
    // Availability alerts can arrive after this title was cached without offers.
    if (id != null && widget.source == DetailSource.notification) {
      context.read<MovieService>().evictMovie(id);
    }
    _load();
  }

  void _beginView() {
    _view?.finish();
    _view = beginDetailView(
        context, CatalogueKind.movie, widget.movieId, widget.source);
  }

  void _sectionsChanged() {
    final movie = _data.movie;
    if (movie != null) {
      _view?.loaded(movie.id, movie.title);
    } else if (_data.error != null && !_data.isLoading) {
      _view?.finish();
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _view?.finish();
    _data.dispose();
    super.dispose();
  }

  Future<void> _refresh() {
    (context.read<FlixiePicksCatalog?>() ?? FlixiePicksCatalog.instance)
        .invalidateMovieLinks();
    return _data.refresh(widget.movieId);
  }

  Future<void> _load() async {
    await _data.load(widget.movieId);
    if (!mounted ||
        _data.movie == null ||
        context.read<AuthProvider>().dbUser == null) {
      return;
    }
    final intent = GuestAccess.takeAction('/movies/${widget.movieId}');
    switch (intent) {
      case 'watchlist':
        if (!_data.inWatchlist) await _actionFlow.toggleWatchlist();
      case 'favorite':
        if (!_data.isFavorite) await _actionFlow.toggleFavorite();
      case 'list':
        await _actionFlow.showAddToListSheet();
      case 'rate':
        await _actionFlow.showRatingSheet();
      case 'log':
        await _actionFlow.showLogWatchSheet();
      case 'read-reviews':
        _data.ensureReviews();
        setState(() => _movieDetailTab = MovieDetailTab.reviews);
      case 'review':
        await _actionFlow.showWriteReviewSheet(context);
      case 'watch-options':
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final target = _providersKey.currentContext;
          if (mounted && target != null) {
            Scrollable.ensureVisible(target,
                duration: const Duration(milliseconds: 250));
          }
        });
      case 'providers':
        await showSettingsEditDetailsSheet(context);
      case 'plan':
        _showWatchRequestSheet();
    }
  }

  @override
  void didUpdateWidget(covariant MovieDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.movieId != widget.movieId) {
      _beginView();
      _data.movie = null;
      _data.isLoading = true;
      _load();
    }
  }

  Widget _optionalSection(String key, String label, Widget child) {
    final state = _data.sectionStates[key];
    if (state == null ||
        (state == 'loading' && _data.loadedSections.contains(key))) {
      return child;
    }
    if (state == 'loading') {
      if (key == 'providers') return const MovieProvidersSkeleton();
      if (key == 'credits') return const MovieCastSkeleton();
      if (key == 'images') return child;
      if (child is SizedBox && child.child == null) {
        return const SizedBox.shrink();
      }
      return ContentPlaceholder(
          label: 'Loading $label',
          style: switch (key) {
            'providers' => ContentPlaceholderStyle.providers,
            'credits' ||
            'images' ||
            'similar' =>
              ContentPlaceholderStyle.posters,
            'reviews' => ContentPlaceholderStyle.review,
            _ => ContentPlaceholderStyle.rows,
          });
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Expanded(
            child: Text('Couldn’t load $label',
                style: TextStyle(color: context.colors.medium))),
        if (state == 'error')
          TextButton(
              onPressed: _data.sectionRetries[key],
              child:
                  Semantics(label: 'Retry $label', child: const Text('Retry'))),
      ]),
    );
  }

  // ---- List Management ------------------------------------------------------

  // ---- Helpers --------------------------------------------------------------

  // ---- Build ----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (_data.isLoading) {
      return Scaffold(
        backgroundColor: context.colors.background,
        body: widget.initialTitle != null
            ? MediaDetailPreview(
                title: widget.initialTitle!,
                poster: widget.initialPoster,
                reserveBackdrop: true)
            : const SafeArea(
                child: MediaDetailScreenSkeleton(reserveBackdrop: true)),
      );
    }

    if (_data.error != null) {
      return Scaffold(
        backgroundColor: context.colors.background,
        appBar: AppBar(
          backgroundColor: context.colors.background,
          leading: const FlixieBackButton(),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  color: context.colors.danger,
                  size: 56,
                ),
                const SizedBox(height: 16),
                Text(
                  'Failed to load film',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  _data.error!,
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _data.isLoading = true;
                      _data.error = null;
                    });
                    _load();
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final movie = _data.movie;
    if (movie == null) {
      return Scaffold(
        backgroundColor: context.colors.background,
        appBar: AppBar(
          backgroundColor: context.colors.background,
          leading: const FlixieBackButton(),
        ),
        body: Center(
          child: Text(
            'Film data is unavailable.',
            style: TextStyle(color: context.colors.medium),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: context.colors.background,
      body: LayoutBuilder(builder: (context, constraints) {
        final canRecommend = canRecommendTitle(context);
        final tablet = constraints.maxWidth >= 900 &&
            MediaQuery.textScalerOf(context).scale(1) <= 1.4;
        final hero = MovieDetailHero(
            region: context.watch<AuthProvider>().dbUser?.watchProviderRegion ??
                'GB',
            key: _heroKey,
            animateBackdropInset: true,
            movie: movie,
            onShare: () => MediaChatShare(context).show(ChatShareMedia(
                id: movie.id,
                title: movie.title,
                posterPath: movie.posterPath)),
            onShowScoreInfo: () => _showTmdbScoreInfo(context));
        return RefreshIndicator(
          color: FlixieColors.primary,
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: hero),
              if (tablet)
                SliverToBoxAdapter(
                    child: FlixieAdaptiveContent(
                        child: FlixieAdaptiveColumns(
                  primary: _buildPageSections(movie,
                      canRecommend: canRecommend, tablet: true),
                  secondary: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 24),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildProviders(),
                              _moviePicks(movie.id),
                              const SizedBox(height: 32),
                              if (context.read<AuthProvider>().dbUser != null)
                                KeyedSubtree(
                                    key: _watchHistoryKey,
                                    child: _buildWatchHistory()),
                            ]),
                      )),
                )))
              else ...[
                SliverToBoxAdapter(
                    child: _buildPageSections(movie,
                        canRecommend: canRecommend, tablet: false)),
              ],
            ],
          ),
        );
      }),
    );
  }

  final _heroKey = GlobalKey();
  final _providersKey = GlobalKey();

  void _guestAccount({bool signIn = false, String intent = 'watch-options'}) {
    GuestAccess.clear();
    GuestAccess.destination = '/movies/${widget.movieId}';
    GuestAccess.action = intent;
    GuestAccess.bookmarkTitle = _data.movie?.title;
    GuestAccess.poster = _data.movie?.posterPath;
    GuestAccess.awaitingAccount = true;
    context.push(signIn ? '/auth/login' : '/auth/signup?entry=movie_detail');
  }

  Widget _buildProviders({bool compact = false}) =>
      context.watch<AuthProvider>().dbUser == null
          ? GuestMovieWatchOptions(
              onSignup: _guestAccount,
              onSignin: () => _guestAccount(signIn: true))
          : _optionalSection(
              'providers',
              'watch providers',
              MovieWatchProvidersSection(
                key: _providersKey,
                compact: compact,
                providers: _data.watchProviders,
                onAddProviders: context.watch<AuthProvider>().dbUser == null ||
                        !_data.loadedSections.contains('your providers')
                    ? null
                    : () async {
                        await showWatchProvidersSetup(context);
                        if (mounted) await _load();
                      },
                userProviderIds: _data.userProviderIds,
                userProviderMatchKeys: _data.userProviderMatchKeys,
                region:
                    context.watch<AuthProvider>().dbUser?.watchProviderRegion ??
                        'GB',
                onChangeRegion: () async {
                  await showSettingsEditDetailsSheet(context);
                  if (mounted) await _load();
                },
              ));

  Widget _buildWatchHistory() => _optionalSection(
      'history',
      'watch history',
      MovieWatchHistorySection(
        entries: _data.movieWatchHistory,
        loading: _data.watchHistoryLoading,
        formatDate: _formatWatchDate,
        onAdd: () => _actionFlow.showLogWatchSheet(),
        onEdit: (entry) => _actionFlow.showLogWatchSheet(entry: entry),
        onDelete: _actionFlow.deleteWatchEntry,
        onCompare: () {
          final userId = context.read<AuthProvider>().dbUser?.id;
          if (userId != null) {
            showRewatchHistory(context,
                userId: userId,
                movieId: _data.movieId!,
                movieTitle: _data.movie?.title ?? 'Watch history');
          }
        },
      ));

  Widget _moviePicks(int id) => DetailWhenVisible(
      key: ValueKey((id, _data.generation)),
      child: TitlePicksSection.movie(id: id));

  Widget _buildPageSections(Movie movie,
          {required bool canRecommend, required bool tablet}) =>
      Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: MovieDetailHeroTokens.movieContentInset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: MovieDetailHeroTokens.heroToWatchSectionGap),
            _buildActionButtons(tablet: tablet),
            SizedBox(
                height: context.watch<AuthProvider>().dbUser == null ? 4 : 18),
            if (!tablet) ...[
              _buildProviders(compact: true),
              _moviePicks(movie.id),
              if (movie.overview?.isNotEmpty == true)
                Divider(height: 36, color: context.colors.tabBarBorder)
              else
                const SizedBox(height: 18),
            ],
            _buildSynopsis(context, movie),
            if (canRecommend) ...[
              const SizedBox(height: 18),
              FriendsHeading(
                  action: RecommendTitleAction(
                      compact: true,
                      ChatShareMedia(
                          id: movie.id,
                          title: movie.title,
                          posterPath: movie.posterPath))),
            ],
            if (_data.friendsActivity.isNotEmpty ||
                _data.sectionStates.containsKey('activity')) ...[
              if (!canRecommend) const SizedBox(height: 18),
              _optionalSection(
                  'activity',
                  'friend activity',
                  MovieFriendsSection(
                    showHeading: !canRecommend,
                    movieId: movie.id,
                    movieTitle: movie.title,
                    onRate: _actionFlow.showRatingSheet,
                    activities: _data.friendsActivity,
                    signedIn: context.read<AuthProvider>().dbUser != null,
                    loading: _data.sectionStates['activity'] == 'loading',
                    summaryLoaded: _data.loadedSections.contains('activity'),
                    hasSummary: _data.loadedSections.contains('activity'),
                    hasError: _data.sectionStates['activity'] == 'error',
                    onReload: () => _data.sectionRetries['activity']?.call(),
                  )),
            ],
            if (context.read<AuthProvider>().dbUser?.id
                case final String viewerId) ...[
              const SizedBox(height: 18),
              MovieFollowingOpinions(
                  key: ValueKey('following:$viewerId:${movie.id}'),
                  movieId: movie.id,
                  viewerId: viewerId),
            ],
            _optionalSection('friend recommendations', 'friend recommendations',
                const SizedBox.shrink()),
            _optionalSection('your providers', 'your streaming services',
                const SizedBox.shrink()),
            _optionalSection('rating', 'your rating', const SizedBox.shrink()),
            const SizedBox(height: 14),
            _buildMovieDetailTabs(),
            const SizedBox(height: 18),
            AnimatedSwitcher(
              key: tablet ? null : _watchHistoryKey,
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: KeyedSubtree(
                key: ValueKey(_movieDetailTab),
                child: _buildSelectedMovieTab(context, movie,
                    showHistory: !tablet),
              ),
            ),
            const SizedBox(height: 110),
          ],
        ),
      );

  // ---- Hero top actions ----------------------------------------------------

  void _showTmdbScoreInfo(BuildContext context) {
    showRatingScoreInfoSheet(context,
        isShow: false,
        usesFlixScore: _data.movie?.usesFlixScore ?? false,
        hasScore: _data.movie?.displayScore != null);
  }

  // ---- Synopsis ------------------------------------------------------------

  Widget _buildSynopsis(BuildContext context, Movie movie) {
    final text = movie.overview;
    if (text == null || text.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(context, 'Story'),
        const SizedBox(height: 8),
        MediaSynopsis(
          text: text,
          style: TextStyle(
              color: context.colors.light, fontSize: 14, height: 1.48),
          expanded: _showFullSynopsis,
          onToggle: () =>
              setState(() => _showFullSynopsis = !_showFullSynopsis),
          actionColor: FlixieColors.primary,
        ),
        if (_data.director != null) ...[
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () => context.push(personDetailPath(
              _data.director!.id,
              source: DetailSource.personCredits,
              parentContentId: movie.id,
              parentContentType: 'movie',
            )),
            child: RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 12.5),
                children: [
                  TextSpan(
                    text: 'Directed by ',
                    style: TextStyle(
                      color: context.colors.medium,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  TextSpan(
                    text: _data.director!.name,
                    style: const TextStyle(
                      color: FlixieColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ---- Watch request -------------------------------------------------------

  void _showWatchRequestSheet() async {
    if (!await GuestAccess.require(context,
        title: 'Plan a watch with friends',
        path: '/movies/${widget.movieId}',
        intent: 'plan')) {
      return;
    }
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final friends = auth.cachedFriends?.friendships ?? [];
    final userId = auth.dbUser?.id;

    if (userId == null) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => MovieWatchRequestSheet(
        movieId: int.tryParse(widget.movieId),
        movieTitle: _data.movie?.title,
        moviePoster: _data.movie?.posterPath,
        requesterId: userId,
        friends: friends,
        fromMovieMatch: widget.fromMovieMatch,
        onSuccess: () {},
        onError: () {
          if (mounted) {
            ScaffoldMessenger.of(context).showFlixieToast(
              FlixieToast(
                  type: FlixieToastType.error,
                  content: const Text('Failed to send watch plan')),
            );
          }
        },
      ),
    );
  }

  // ---- CTA buttons ---------------------------------------------------------

  Widget _buildActionButtons({required bool tablet}) {
    final signedIn = context.watch<AuthProvider>().dbUser != null;
    if (!signedIn) {
      return GuestMovieActions(
        saved: _data.inWatchlist,
        saving: _data.currentlyUpdating != null,
        onLog: () => _actionFlow.showLogWatchSheet(),
        onSave: () => _actionFlow.toggleWatchlist(),
        onShare: () => MediaChatShare(context).show(ChatShareMedia(
            id: _data.movie!.id,
            title: _data.movie!.title,
            posterPath: _data.movie!.posterPath)),
        onSignup: _guestAccount,
      );
    }
    final enabled = _data.currentlyUpdating == null;
    final movie = _data.movie!;
    final listed = _data.myListsContainingMovie.isNotEmpty;

    void track(String action) {
      context
          .read<AnalyticsController?>()
          ?.detailActionTapped(contentType: 'movie', action: action);
    }

    Widget secondaryAction(String label, IconData icon, VoidCallback onTap,
        {String? badge,
        bool active = false,
        bool loading = false,
        int flex = 2}) {
      return Expanded(
          flex: flex,
          child: MediaDetailAction(
            compact: true,
            mutedLabel: true,
            icon: icon,
            label: label,
            badge: badge,
            isActive: active,
            isLoading: loading,
            onTap: !enabled
                ? null
                : () {
                    track(label.toLowerCase());
                    onTap();
                  },
          ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MovieWatchActions(
          entries: _data.movieWatchHistory,
          knownWatched: _data.isWatched,
          formatDate: _formatWatchDate,
          loading: _data.watchHistoryLoading && !_data.watchHistoryLoaded,
          onRetry: _data.sectionStates['history'] == 'error'
              ? _data.sectionRetries['history']
              : null,
          onHistory: () => _openHistory(tablet: tablet),
          onLog: !enabled
              ? null
              : () {
                  track('log_watch');
                  _actionFlow.showLogWatchSheet();
                },
          onRate: !enabled
              ? null
              : (entry) {
                  track('rate');
                  _actionFlow.showLogWatchSheet(entry: entry);
                },
          saved: _data.inWatchlist,
          saving: _data.currentlyUpdating == ListUpdateType.watchlist,
          onWatchlist: !enabled
              ? null
              : () {
                  track('watchlist');
                  _actionFlow.toggleWatchlist();
                },
        ),
        LayoutBuilder(builder: (context, constraints) {
          final labelSize = MediaQuery.textScalerOf(context).scale(12);
          final wide = constraints.maxWidth >= 35 * labelSize;
          return MovieWatchlistActions(
            movie: WatchlistMovieDetails(
              id: movie.id,
              title: movie.title,
              posterPath: movie.posterPath,
              releaseDate: movie.releaseDate,
            ),
            enabled: enabled,
            saved: _data.inWatchlist,
            ensureSaved: () async {
              if (!_data.inWatchlist) {
                await _actionFlow.toggleWatchlist(forPair: true);
              }
              return mounted && _data.inWatchlist;
            },
            shortcuts: [
              secondaryAction(
                  context.l10n.favourite,
                  _data.isFavorite ? Icons.favorite : Icons.favorite_outline,
                  _actionFlow.toggleFavorite,
                  flex: labelSize > 17 ? 3 : 2,
                  active: _data.isFavorite,
                  loading: _data.currentlyUpdating == ListUpdateType.favorite),
              secondaryAction(
                  'List',
                  listed
                      ? Icons.playlist_add_check_rounded
                      : Icons.playlist_add_rounded,
                  _actionFlow.showAddToListSheet,
                  active: listed),
              secondaryAction(
                  'Plan', Icons.group_add_outlined, _showWatchRequestSheet,
                  badge: wide ? 'Watch with someone' : null,
                  flex: wide ? 3 : 2),
            ],
          );
        }),
      ],
    );
  }

  void _openHistory({required bool tablet}) {
    if (!tablet) setState(() => _movieDetailTab = MovieDetailTab.activity);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _watchHistoryKey.currentContext;
      if (mounted && target != null) {
        Scrollable.ensureVisible(target,
            alignment: .1, duration: const Duration(milliseconds: 250));
      }
    });
  }

  String _formatWatchDate(String? iso) {
    final dt = DateTime.tryParse(iso ?? '');
    if (dt == null) return 'Unknown date';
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

  Widget _buildMovieDetailTabs() {
    return Row(
        children: MovieDetailTab.values.map((tab) {
      final selected = _movieDetailTab == tab;
      return Expanded(
          child: Semantics(
              selected: selected,
              button: true,
              child: InkWell(
                  onTap: () {
                    if (_movieDetailTab == tab) return;
                    context.read<AnalyticsController?>()?.detailTabSelected(
                        contentType: 'movie', tab: tab.name);
                    if (tab == MovieDetailTab.reviews) _data.ensureReviews();
                    setState(() => _movieDetailTab = tab);
                  },
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                    decoration: BoxDecoration(
                        border: Border(
                            bottom: BorderSide(
                                color: selected
                                    ? context.colors.primaryText
                                    : context.colors.tabBarBorder,
                                width: selected ? 3 : 1))),
                    alignment: Alignment.center,
                    child: tab == MovieDetailTab.reviews
                        ? ReviewCountLabel(
                            key: ValueKey(_data.generation),
                            onVisible: _data.needsReviewFallback
                                ? _data.ensureReviews
                                : null,
                            count: _data.reviewCount,
                            style: TextStyle(
                                color: selected
                                    ? context.colors.textPrimary
                                    : context.colors.light,
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500),
                          )
                        : Text(
                            switch (tab) {
                              MovieDetailTab.overview => 'Overview',
                              MovieDetailTab.reviews => 'Reviews',
                              MovieDetailTab.activity => 'My Activity',
                              MovieDetailTab.details => 'Details',
                            },
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: selected
                                    ? context.colors.textPrimary
                                    : context.colors.light,
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500)),
                  ))));
    }).toList());
  }

  Widget _buildSelectedMovieTab(BuildContext context, Movie movie,
      {bool showHistory = true}) {
    return switch (_movieDetailTab) {
      MovieDetailTab.overview => OnDetailVisible(
          key: ValueKey(_data.generation),
          onVisible: () {
            if (_movieDetailTab == MovieDetailTab.overview) {
              _data.ensureOverview();
            }
          },
          child: _tabContent([
            if (movie.genres?.any((genre) => isVisibleGenre(genre.name)) ==
                true)
              OverviewGenres(genres: movie.genres!.map((genre) => genre.name)),
            if (movie.collection != null)
              MovieCollectionCard(
                  collection: movie.collection!,
                  onReturn: () {
                    if (!mounted) return;
                    setState(() => _data.inWatchlist = context
                            .read<AuthProvider>()
                            .dbUser
                            ?.isMovieInWatchlist(movie.id) ??
                        false);
                  }),
            if (movie.videos?.isNotEmpty == true)
              MovieTrailersSection(movie: movie),
            if (_data.extras.isNotEmpty)
              TitleVideosSection(
                  key: ValueKey('movie-extras-${movie.id}'),
                  videos: _data.extras),
            _optionalSection(
                'credits', 'cast and crew', _buildTopCastSection(context)),
            _optionalSection(
                'images',
                'images',
                MoviePhotosSection(
                    key: ValueKey('photos-${movie.id}-${_data.generation}'),
                    movie: movie,
                    images: _data.movieImages,
                    loading: _data.movieImagesLoading,
                    galleryState: _data.sectionStates['gallery'],
                    loadGallery: _data.ensureFullGallery)),
            _optionalSection(
                'similar', 'similar films', _buildMoreLikeThisSection(context)),
          ])),
      MovieDetailTab.reviews => _tabContent([
          _optionalSection(
              'reviews', 'reviews', _buildUserReviewsSection(context)),
        ]),
      MovieDetailTab.activity => _tabContent([
          if (showHistory) _buildWatchHistory(),
          _optionalSection('lists', 'lists', _buildListsSection(context)),
          _optionalSection(
              'friend lists', 'friends’ lists', const SizedBox.shrink()),
        ]),
      MovieDetailTab.details => _tabContent([
          if (movie.tagline?.trim().isNotEmpty == true)
            Text(movie.tagline!, style: Theme.of(context).textTheme.bodyMedium),
          RegionalTitleInfo(
              id: movie.id,
              region:
                  context.watch<AuthProvider>().dbUser?.watchProviderRegion ??
                      'GB'),
          FilmInfoCard(
            director: null,
            writers: _data.writers,
            producers: _data.producers,
            movie: movie,
          ),
          ExternalLinksSection(movie: movie),
        ]),
    };
  }

  Widget _tabContent(List<Widget> sections) {
    final visibleSections = sections
        .where((section) => !(section is SizedBox &&
            section.child == null &&
            section.width == 0 &&
            section.height == 0))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < visibleSections.length; index++) ...[
          if (index > 0)
            const SizedBox(height: MovieDetailHeroTokens.sectionSpacing),
          visibleSections[index],
        ],
      ],
    );
  }

  // ---- Friends activity --------------------------------------------------

  Widget _buildListsSection(BuildContext context) {
    final ownLists = _data.myListsContainingMovie
        .map((list) => MediaDetailListItem(
              id: list.id,
              name: list.name,
              visibility: list.visibility,
              posterUrls: list.previewPosterUrls,
              itemCount: list.itemCount ??
                  (list.movieCount ?? 0) + (list.showCount ?? 0),
              ownerId: list.userId,
            ))
        .toList(growable: false);
    final friendLists = _data.friendsListsContainingMovie
        .map((entry) => MediaDetailListItem(
              id: entry.listId,
              name: entry.listName,
              visibility: entry.visibility ?? 'PUBLIC',
              posterUrls: entry.previewPosterUrls,
              itemCount: entry.movieCount ?? 0,
              ownerId: entry.friendUserId,
              ownerUsername: entry.friendName,
              ownerAvatar: entry.friendAvatar,
              ownerBadges: entry.profileBadges,
            ))
        .toList(growable: false);

    return MediaListsSection(
      ownLists: ownLists,
      friendLists: friendLists,
      loading: _data.listsContainingMovieLoading,
      itemLabel: 'films',
      onEdit: _actionFlow.showAddToListSheet,
      onSeeAll: () => context.push('/movie-lists'),
      onOpenList: (item) => context.push(
        '/movie-lists/${item.id}'
        '?name=${Uri.encodeComponent(item.name)}'
        '&owner=${Uri.encodeComponent(item.ownerId ?? '')}',
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) =>
      FlixieSectionHeader(title: title);

  // ---- Photos -------------------------------------------------------------

  // ---- Trailers -----------------------------------------------------------

  // ---- Where to watch ------------------------------------------------------

  // ---- Top cast ------------------------------------------------------------

  void _showAllCast(BuildContext context) {
    context.push(
      '/movies/${widget.movieId}/cast',
      extra: _data.hasMoreCast
          ? TitleCast.preview(_data.movie?.title)
          : TitleCast.movie(_data.cast, title: _data.movie?.title),
    );
  }

  Widget _buildTopCastSection(BuildContext context) {
    if (_data.cast.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionHeader(context, 'Top Cast'),
            TextButton(
              onPressed: () => _showAllCast(context),
              child: const Row(
                children: [
                  Text(
                    'See all',
                    style: TextStyle(
                      color: FlixieColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: FlixieColors.primary,
                    size: 18,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: CastCard.heightFor(context),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _data.cast.length > 6 ? 6 : _data.cast.length,
            separatorBuilder: (_, __) => const SizedBox(width: 16),
            itemBuilder: (context, i) => CastCard(
              member: _data.cast[i],
              parentContentId: int.parse(widget.movieId),
              parentContentType: 'movie',
            ),
          ),
        ),
      ],
    );
  }

  // ---- Write review -------------------------------------------------------

  // ---- User reviews --------------------------------------------------------

  Widget _buildUserReviewsSection(BuildContext context) => MediaReviewsSection(
        key: ValueKey(widget.movieId),
        onRate: _actionFlow.showRatingSheet,
        page: _data.reviewPage,
        mediaTitle: _data.movie?.title,
        mediaPoster: _data.movie?.posterPath,
        onJoin: () => _guestAccount(intent: 'read-reviews'),
        onSignin: () => _guestAccount(signIn: true, intent: 'read-reviews'),
        currentUserId: context.read<AuthProvider>().dbUser?.id,
        onWriteReview: () => _actionFlow.showWriteReviewSheet(context),
      );

  // ---- More like this ------------------------------------------------------

  Widget _buildMoreLikeThisSection(BuildContext context) {
    if (_data.similar.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(context, 'More like this'),
        const SizedBox(height: 8),
        SizedBox(
          height: 210,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _data.similar.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) =>
                SimilarMovieCard(movie: _data.similar[i]),
          ),
        ),
      ],
    );
  }
}
