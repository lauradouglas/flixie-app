import 'dart:async';

import '../widgets/regional_title_info.dart';
import '../widgets/title_videos_section.dart';
import 'package:flixie_app/l10n/localization.dart';
import '../widgets/genre_chip.dart';
import 'package:flixie_app/core/utils/genre_catalogue.dart';
import '../../../settings/presentation/widgets/watch_providers_sheet.dart';
import 'package:flixie_app/features/flixie_picks/data/flixie_picks_catalog.dart';
import 'package:flixie_app/features/flixie_picks/presentation/widgets/title_picks_section.dart';
import '../widgets/on_detail_visible.dart';
import 'package:flixie_app/features/movies/presentation/widgets/review_count_label.dart';
import '../widgets/show_viewing_timeline.dart';
import 'package:flixie_app/features/sharing/presentation/media_chat_share.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/recommend_title_sheet.dart';
import 'package:flixie_app/features/settings/presentation/widgets/settings_edit_profile_sheet.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import '../widgets/show_detail_metadata.dart';
import '../show_detail_action_flow.dart';
import '../controllers/show_detail_controller.dart';
import '../controllers/season_ratings_controller.dart';
import '../widgets/season_ratings_section.dart';
import '../widgets/show_friends_section.dart';
import '../widgets/movie_friends_section.dart' show FriendsHeading;
import '../widgets/show_episode_sheet.dart';
import '../widgets/show_episodes_section.dart';
import 'package:flixie_app/features/episode_messages/presentation/pages/episode_composer.dart';
import '../widgets/show_watch_providers_section.dart';
import '../widgets/show_detail_hero.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_detail_images.dart';
import 'package:flixie_app/core/widgets/flixie_back_button.dart';
import 'package:flixie_app/core/widgets/flixie_section_header.dart';
import 'package:flixie_app/features/movies/presentation/widgets/media_detail_action.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/features/settings/data/episode_spoiler_preference.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/features/saved_for_us/presentation/widgets/save_for_us_sheet.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/widgets/media_reviews_section.dart';
import 'package:flixie_app/features/movies/presentation/widgets/media_lists_section.dart';
import '../detail_view_analytics.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:flixie_app/core/utils/skeleton.dart';

enum _ShowDetailTab { overview, episodes, ratings, reviews, activity }

class ShowDetailScreen extends StatefulWidget {
  const ShowDetailScreen({
    super.key,
    required this.showId,
    this.source = DetailSource.unknown,
    this.initialTitle,
    this.initialPoster,
  });

  final String showId;
  final DetailSource source;
  final String? initialTitle;
  final String? initialPoster;

  @override
  State<ShowDetailScreen> createState() => _ShowDetailScreenState();
}

class _ShowDetailScreenState extends State<ShowDetailScreen> {
  late final ShowDetailController _data;
  PendingCatalogueOpen? _view;
  late final SeasonRatingsController _seasonRatings;
  ShowDetailActionFlow get _flow =>
      ShowDetailActionFlow(context: context, data: _data);
  bool _hideEpisodeSpoilers = EpisodeSpoilerPreference.instance.hide;
  bool _savingSpoilerPreference = false;

  bool _showAllSeasons = false;
  final _tabContentKey = GlobalKey();
  _ShowDetailTab _selectedTab = _ShowDetailTab.overview;

  static const _primary = FlixieColors.primary;

  @override
  void initState() {
    super.initState();
    _data = ShowDetailController(auth: context.read<AuthProvider>())
      ..addListener(_dataChanged);
    _seasonRatings = SeasonRatingsController(
        auth: context.read<AuthProvider>(),
        showId: int.tryParse(widget.showId) ?? 0)
      ..addListener(_dataChanged);
    EpisodeSpoilerPreference.instance.addListener(_spoilerPreferenceChanged);
    _beginView();
    _restoreSpoilerPreference();
  }

  void _beginView() {
    _view?.finish();
    _view = beginDetailView(
        context, CatalogueKind.show, widget.showId, widget.source);
  }

  void _dataChanged() {
    final show = _data.show;
    if (show != null) {
      _view?.loaded(show.id, show.name);
    } else if (_data.error != null && !_data.isLoading) {
      _view?.finish();
    }
    if (mounted) setState(() {});
  }

  void _spoilerPreferenceChanged() {
    if (!mounted) return;
    setState(() {
      _hideEpisodeSpoilers = EpisodeSpoilerPreference.instance.hide;
      _savingSpoilerPreference = EpisodeSpoilerPreference.instance.saving;
    });
  }

  @override
  void dispose() {
    _view?.finish();
    EpisodeSpoilerPreference.instance.removeListener(_spoilerPreferenceChanged);
    _data.removeListener(_dataChanged);
    _data.dispose();
    _seasonRatings.removeListener(_dataChanged);
    _seasonRatings.dispose();
    super.dispose();
  }

  Future<void> _restoreSpoilerPreference() async {
    try {
      if (!EpisodeSpoilerPreference.instance.loaded) {
        await EpisodeSpoilerPreference.instance.load();
      }
      _spoilerPreferenceChanged();
    } catch (_) {
      // Keep the current choice when storage is unavailable.
    }
    if (mounted) await _load();
  }

  Future<void> _setHideEpisodeSpoilers(bool value) async {
    try {
      await EpisodeSpoilerPreference.instance.setHidden(value);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
            type: FlixieToastType.error,
            content: const Text(
                'Couldn’t save your spoiler preference. Please try again.')));
      }
    }
  }

  @override
  void didUpdateWidget(covariant ShowDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showId != widget.showId) {
      _beginView();
      _showAllSeasons = false;
      _data.load(widget.showId);
      _seasonRatings.setShow(int.tryParse(widget.showId) ?? 0);
    }
  }

  Future<void> _load() async {
    await _data.load(widget.showId);
    if (_selectedTab == _ShowDetailTab.ratings) await _seasonRatings.load();
    if (!mounted ||
        _data.show == null ||
        context.read<AuthProvider>().dbUser == null) {
      return;
    }
    final episodeId = GuestAccess.episodeId;
    final seasonNumber = GuestAccess.seasonNumber;
    final intent = GuestAccess.takeAction('/shows/${widget.showId}');
    if (seasonNumber != null && (intent == 'episode' || intent == 'season')) {
      if (!await _data.selectSeason(seasonNumber) || !mounted) return;
    }
    switch (intent) {
      case 'watchlist':
        if (!_data.inWatchlist) await _flow.toggleWatchlist();
      case 'favorite':
        if (!_data.isFavorite) await _flow.toggleFavorite();
      case 'list':
        await _flow.showAddToListSheet();
      case 'episode':
        final episode = TvShowEpisodeProgress(_data.show!)
            .allEpisodes
            .where((e) => e.id == episodeId)
            .firstOrNull;
        if (episode != null) await _flow.setEpisodeWatched(episode, true);
      case 'season':
        final season = _data.show!.seasons
            .where((s) => s.seasonNumber == seasonNumber)
            .firstOrNull;
        if (season != null) await _flow.setSeasonWatched(season, true);
      case 'rate':
        _flow.showRatingSheet();
      case 'rate-season':
        await _seasonRatings.load();
        if (!mounted) return;
        final season = _seasonRatings.data?.seasons
            .where((s) => s.seasonNumber == seasonNumber)
            .firstOrNull;
        if (season != null) {
          setState(() => _selectedTab = _ShowDetailTab.ratings);
          await _flow.showSeasonRatingSheet(_seasonRatings, season);
        }
      case 'read-reviews':
        _data.ensureReviews();
        setState(() => _selectedTab = _ShowDetailTab.reviews);
      case 'review':
        await _flow.showWriteReviewSheet();
      case 'providers':
        await showSettingsEditDetailsSheet(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: !_data.isLoading && _data.error != null
          ? AppBar(leading: const FlixieBackButton())
          : null,
      body: _data.isLoading
          ? widget.initialTitle != null
              ? MediaDetailPreview(
                  title: widget.initialTitle!,
                  poster: widget.initialPoster,
                  reserveBackdrop: true)
              : const SafeArea(
                  child: MediaDetailScreenSkeleton(reserveBackdrop: true))
          : _data.error != null
              ? _ErrorState(message: _data.error!, onRetry: _load)
              : _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final show = _data.show!;
    return RefreshIndicator(
      color: _primary,
      onRefresh: () {
        (context.read<FlixiePicksCatalog?>() ?? FlixiePicksCatalog.instance)
            .invalidateShowLinks();
        _data.service.invalidateViewerProviders();
        return _load();
      },
      child: SafeArea(
          top: false,
          bottom: false,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              _buildSliverAppBar(context, show),
              if (_data.detailErrors.isNotEmpty)
                SliverToBoxAdapter(
                    child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: [
                    const Expanded(child: Text('Some details couldn’t load.')),
                    TextButton(onPressed: _load, child: const Text('Retry')),
                  ]),
                )),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildActions(),
                      SaveForUsAction(
                          MovieShort(
                              id: show.id,
                              name: show.name,
                              poster: show.posterPath,
                              mediaType: 'show'),
                          enabled: _data.updatingAction == null,
                          ensureSaved: () async {
                        if (!_data.inWatchlist) {
                          await _flow.toggleWatchlist(forPair: true);
                        }
                        return mounted && _data.inWatchlist;
                      }),
                      // The provider header centres its text in a 48px country
                      // touch target. Allow for that inset in the visible gap.
                      SizedBox(
                          height:
                              TvShowEpisodeProgress(show).hasStarted ? 16 : 2),
                      if (TvShowEpisodeProgress(show).hasStarted) ...[
                        _buildEpisodeProgressBanner(show),
                        const SizedBox(height: 18),
                      ],
                      _buildProviderSection(show),
                      DetailWhenVisible(
                        key: ValueKey((show.id, _data.generation)),
                        child: TitlePicksSection.show(id: show.id),
                      ),
                      const SizedBox(height: 18),
                      if (!TvShowEpisodeProgress(show).hasStarted) ...[
                        _buildEpisodeProgressBanner(show),
                        const SizedBox(height: 18),
                      ],
                    ],
                  ),
                ),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _ShowTabsHeaderDelegate(
                  reviewCount: _data.reviewCount,
                  selected: _selectedTab,
                  onReviewsVisible:
                      _data.needsReviewFallback ? _data.ensureReviews : null,
                  generation: _data.generation,
                  onSelected: (tab) {
                    if (_selectedTab == tab) return;
                    context
                        .read<AnalyticsController?>()
                        ?.detailTabSelected(contentType: 'show', tab: tab.name);
                    if (tab == _ShowDetailTab.reviews) _data.ensureReviews();
                    setState(() => _selectedTab = tab);
                    if (tab == _ShowDetailTab.ratings &&
                        _seasonRatings.data == null &&
                        !_seasonRatings.loading) {
                      _seasonRatings.load();
                    }
                  },
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  key: _tabContentKey,
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 110),
                  child: _buildSelectedTab(context, show),
                ),
              ),
            ],
          )),
    );
  }

  Widget _buildSelectedTab(BuildContext context, TvShow show) {
    switch (_selectedTab) {
      case _ShowDetailTab.overview:
        final hasSynopsis = show.overview?.trim().isNotEmpty == true;
        final friendSummary = _data.friendSummary ?? show.friendSummary;
        final canRecommend = canRecommendTitle(context);
        final sections = [
          if (hasSynopsis)
            Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildSynopsis(context, show)),
          if (canRecommend)
            FriendsHeading(
                action: RecommendTitleAction(
                    compact: true,
                    ChatShareMedia(
                        id: show.id,
                        title: show.name,
                        posterPath: show.posterPath,
                        isShow: true))),
          if (friendSummary != null)
            ShowFriendsSection(
                showId: show.id,
                showHeading: !canRecommend,
                summary: friendSummary),
          _buildSeasonOverview(show),
          if (_data.extras.isNotEmpty)
            TitleVideosSection(
                key: ValueKey('show-extras-${show.id}'), videos: _data.extras),
          _buildCastSection(context, show),
          _buildSimilarSection(context, show),
          _buildShowInfoSection(context, show),
          RegionalTitleInfo(
              id: show.id,
              isShow: true,
              region:
                  context.watch<AuthProvider>().dbUser?.watchProviderRegion ??
                      'GB'),
        ]
            .where((child) => !(child is SizedBox &&
                child.child == null &&
                child.height == 0))
            .toList();
        return OnDetailVisible(
            key: ValueKey(_data.generation),
            onVisible: _data.ensureOverview,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (show.genres.any(isVisibleGenre))
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: OverviewGenres(genres: show.genres),
                ),
              for (var index = 0; index < sections.length; index++) ...[
                if (index > 0 && !(hasSynopsis && index == 1)) _sectionGap(),
                sections[index],
              ],
            ]));
      case _ShowDetailTab.episodes:
        return _buildSeasonsAndEpisodesSection(show);
      case _ShowDetailTab.ratings:
        return SeasonRatingsSection(
          key: ValueKey('season-ratings-${show.id}'),
          data: _seasonRatings.data,
          loading: _seasonRatings.loading,
          failed: _seasonRatings.failed,
          signedIn: _seasonRatings.signedIn,
          onRetry: _seasonRatings.load,
          onRate: (season) =>
              _flow.showSeasonRatingSheet(_seasonRatings, season),
        );
      case _ShowDetailTab.reviews:
        return _buildReviewsTab();
      case _ShowDetailTab.activity:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _buildProgressSection(show),
          const SizedBox(height: 24),
          _buildListsSection(context),
        ]);
    }
  }

  Widget _sectionGap() => const SizedBox(height: 24);

  void _joinForReview({bool signIn = false}) {
    GuestAccess.clear();
    GuestAccess.destination = '/shows/${widget.showId}';
    GuestAccess.action = 'read-reviews';
    GuestAccess.bookmarkTitle = _data.show?.name;
    GuestAccess.poster = _data.show?.posterPath;
    GuestAccess.awaitingAccount = true;
    context.push(signIn ? '/auth/login' : '/auth/signup?entry=show_detail');
  }

  Widget _buildReviewsTab() => MediaReviewsSection(
        key: ValueKey(widget.showId),
        onRate: _flow.showRatingSheet,
        page: _data.reviewPage,
        mediaTitle: _data.show?.name,
        mediaPoster: _data.show?.posterPath,
        onJoin: _joinForReview,
        onSignin: () => _joinForReview(signIn: true),
        currentUserId: context.read<AuthProvider>().dbUser?.id,
        onWriteReview: _flow.showWriteReviewSheet,
        loading: _data.reviewsLoading,
        failed: _data.reviewsFailed,
        onRetry: _data.reloadReviews,
      );

  Widget _buildSliverAppBar(BuildContext context, TvShow show) =>
      ShowDetailHero(
          region:
              context.watch<AuthProvider>().dbUser?.watchProviderRegion ?? 'GB',
          show: show,
          animateBackdropInset: true,
          onShare: () => MediaChatShare(context).show(ChatShareMedia(
              id: show.id,
              title: show.name,
              posterPath: show.posterPath,
              isShow: true)));

  Widget _buildSynopsis(BuildContext context, TvShow show) {
    final text = show.overview;
    if (text == null || text.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildSectionHeader(context, 'About the show'),
      const SizedBox(height: 10),
      Text(text,
          style: TextStyle(
              color: context.colors.light, fontSize: 14, height: 1.7)),
    ]);
  }

  Widget _buildSectionHeader(BuildContext context, String title) =>
      FlixieSectionHeader(title: title);

  BoxDecoration _movieCardDecoration() {
    return BoxDecoration(
      color: context.colors.surface.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
    );
  }

  Widget _buildShowInfoSection(BuildContext context, TvShow show) =>
      ShowInfoSection(show: show, credits: _data.crew);

  Widget _buildCastSection(BuildContext context, TvShow show) =>
      ShowCastSection(
          show: show, credits: _data.cast, hasMoreCast: _data.hasMoreCast);

  Widget _buildSimilarSection(BuildContext context, TvShow show) =>
      ShowSimilarSection(show: show);

  Widget _episodeLoadingState() {
    if (_data.detailsLoading) {
      return const ContentPlaceholder(
          label: 'Loading episodes and progress', rows: 2);
    }
    return Row(children: [
      const Expanded(child: Text('Episodes and progress couldn’t load.')),
      TextButton(
          onPressed: () => _data.retrySection('episodes'),
          child: const Text('Retry')),
    ]);
  }

  Widget _buildSeasonsAndEpisodesSection(TvShow show) => ShowEpisodesSection(
      show: show,
      selectedSeason: _data.selectedSeasonNumber,
      onCatchUp: () => _flow.openEpisodeCatchUp(),
      updatingRange: _data.updatingRange,
      undoTick: _data.undoTick,
      updatingSeasons: _data.updatingSeasonNumbers,
      updatingEpisodes: _data.updatingEpisodeIds,
      hideSpoilers: _hideEpisodeSpoilers,
      savingSpoilers: _savingSpoilerPreference,
      loading: _data.detailsLoading,
      loaded: _data.loadedDetails.contains('episodes'),
      failed: _data.detailErrors.contains('episodes'),
      onRetry: () => _data.retrySection('episodes'),
      onSeasonSelected: _data.selectSeason,
      seasonFailed: _data.failedSeasons.contains(_data.selectedSeasonNumber),
      onSpoilersChanged: _setHideEpisodeSpoilers,
      onSeasonWatched: _flow.setSeasonWatched,
      onEpisodeWatched: (episode, watched) => _flow.setEpisodeWatched(
          episode, watched, inlineUndo: show.supportsEpisodeCatchUp),
      onMessage: context.watch<AuthProvider>().dbUser == null
          ? null
          : (episode) => composeEpisodeMessage(context, show, episode),
      onOpenEpisode: _showEpisodeSheet);

  Widget _buildEpisodeProgressBanner(TvShow show) {
    if (!_data.loadedDetails.contains('episodes') &&
        (_data.detailsLoading || _data.detailErrors.contains('episodes'))) {
      return _episodeLoadingState();
    }
    final next = TvShowEpisodeProgress(show).nextReleased;
    return ShowViewingTimeline(
      show: show,
      reminderEnabled: _data.episodeReminderEnabled,
      savingReminder: _data.savingEpisodeReminder,
      reminderFailed: _data.episodeReminderFailed,
      onToggleReminder:
          _data.detailsLoading ? null : _data.toggleEpisodeReminder,
      hideSpoilers: _hideEpisodeSpoilers,
      busy: _data.updatingRange ||
          next != null && _data.updatingEpisodeIds.contains(next.id),
      onMarkWatched:
          next == null ? null : () => _flow.setEpisodeWatched(next, true),
      onOpenEpisode: _showEpisodeSheet,
      onViewEpisodes: () => _openEpisodes(next?.seasonNumber),
    );
  }

  void _openEpisodes([int? season]) {
    setState(() => _selectedTab = _ShowDetailTab.episodes);
    if (season != null) unawaited(_data.selectSeason(season));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _tabContentKey.currentContext;
      if (mounted && target != null) {
        Scrollable.ensureVisible(target,
            alignment: .15, duration: const Duration(milliseconds: 250));
      }
    });
  }

  Widget _buildSeasonOverview(TvShow show) {
    if (show.seasons.isEmpty) return const SizedBox.shrink();
    final seasons = _showAllSeasons ? show.seasons : show.seasons.take(3);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: _buildSectionHeader(context, 'Seasons')),
        Flexible(
          child: Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              style: TextButton.styleFrom(
                  alignment: Alignment.centerRight, padding: EdgeInsets.zero),
              onPressed: () => _openEpisodes(),
              child: const Text('All episodes', textAlign: TextAlign.end),
            ),
          ),
        ),
      ]),
      for (final season in seasons) ...[
        InkWell(
          onTap: () => _openEpisodes(season.seasonNumber),
          child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(children: [
                SizedBox(
                  width: 40,
                  height: 60,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: ShowPoster(path: season.posterPath),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 5,
                        children: [
                      Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                season.seasonNumber == 0
                                    ? 'Specials'
                                    : season.name,
                                style: TextStyle(
                                    color: context.colors.white,
                                    fontWeight: FontWeight.w600)),
                            Text('${season.resolvedEpisodeCount} episodes',
                                style: TextStyle(
                                    color: context.colors.light, fontSize: 12)),
                          ]),
                      Text(
                          season.watchedEpisodeCount == 0
                              ? 'Not started'
                              : season.resolvedEpisodeCount > 0 &&
                                      season.watchedEpisodeCount >=
                                          season.resolvedEpisodeCount
                                  ? 'Watched'
                                  : '${season.watchedEpisodeCount} of ${season.resolvedEpisodeCount} watched',
                          style: TextStyle(
                              color: context.colors.light, fontSize: 12)),
                    ])),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right,
                    size: 18, color: context.colors.light),
              ])),
        ),
        Divider(height: 1, color: context.colors.tabBarBorder),
      ],
      if (show.seasons.length > 3)
        TextButton(
            onPressed: () => setState(() => _showAllSeasons = !_showAllSeasons),
            child: Text(_showAllSeasons
                ? 'Show fewer seasons'
                : 'Show remaining seasons')),
    ]);
  }

  void _showEpisodeSheet(TvEpisode episode) {
    final flow = _flow;
    final show = _data.show;
    final earlier = show == null
        ? 0
        : show
            .episodesForSeason(episode.seasonNumber)
            .where((e) =>
                !e.watched &&
                e.episodeNumber < episode.episodeNumber &&
                TvShowEpisodeProgress(show).isReleased(e))
            .length;
    showShowEpisodeSheet(context, episode,
        onMessage: show != null &&
                episode.watched &&
                episode.seasonNumber > 0 &&
                !_data.progressBusy &&
                context.read<AuthProvider>().dbUser != null
            ? () => composeEpisodeMessage(context, show, episode)
            : null,
        onCatchUpThrough: show?.supportsEpisodeCatchUp == true &&
                episode.seasonNumber > 0 &&
                (episode.seasonNumber > 1 || episode.episodeNumber > 1) &&
                !_data.progressBusy
            ? () => flow.openEpisodeCatchUp(episode)
            : null,
        hideSpoilers: _hideEpisodeSpoilers && !episode.watched,
        earlierUnwatched: earlier,
        onCatchUp: (include) =>
            flow.catchUpToEpisode(episode, includeSelected: include),
        onToggleWatched: () =>
            flow.setEpisodeWatched(episode, !episode.watched));
  }

  Widget _buildProviderSection(TvShow show) => ShowWatchProvidersSection(
      providers: _data.watchProviders,
      onAddProviders: context.watch<AuthProvider>().dbUser == null ||
              !_data.loadedDetails.contains('your services')
          ? null
          : () async {
              await showWatchProvidersSetup(context);
              if (mounted) await _load();
            },
      userProviderIds: _data.userProviderIds,
      userProviderMatchKeys: _data.userProviderMatchKeys,
      region: context.select<AuthProvider, String>(
          (auth) => auth.dbUser?.watchProviderRegion ?? 'GB'),
      loading: _data.pendingDetails.contains('streaming services'),
      loaded: _data.loadedDetails.contains('streaming services'),
      failed: _data.detailErrors.contains('streaming services'),
      onRetry: () => _data.retrySection('streaming services'),
      onRegionChanged: _load);

  Widget _buildActions() {
    final signedIn = context.watch<AuthProvider>().dbUser != null;
    Widget divider() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: VerticalDivider(
            width: 1, thickness: 1, color: context.colors.tabBarBorder));
    return Container(
      decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(14)),
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: _statusActionItem(
            icon: _data.userRating != null
                ? Icons.star_rounded
                : Icons.star_outline_rounded,
            label: 'Rate',
            badge: _data.userRating != null ? '${_data.userRating!}/10' : null,
            color: context.colors.tertiary,
            isActive: _data.userRating != null,
            isLoading: _data.isRatingLoading,
            onTap: _data.updatingAction != null || _data.isRatingLoading
                ? null
                : _flow.showRatingSheet,
          ),
        ),
        divider(),
        Expanded(
          child: _statusActionItem(
            icon: _data.inWatchlist ? Icons.bookmark : Icons.bookmark_outline,
            label: 'Watchlist',
            color: context.colors.warning,
            isActive: _data.inWatchlist,
            isLoading: _data.updatingAction == ShowDetailAction.watchlist,
            onTap: _data.updatingAction != null ? null : _flow.toggleWatchlist,
          ),
        ),
        if (signedIn) divider(),
        if (signedIn)
          Expanded(
            child: _statusActionItem(
              icon: _data.isFavorite ? Icons.favorite : Icons.favorite_outline,
              label: context.l10n.favourite,
              color: context.colors.danger,
              isActive: _data.isFavorite,
              isLoading: _data.updatingAction == ShowDetailAction.favorite,
              onTap: _data.updatingAction != null ? null : _flow.toggleFavorite,
            ),
          ),
        if (signedIn) divider(),
        if (signedIn)
          Expanded(
            child: _statusActionItem(
              icon: _data.myListsContainingShow.isNotEmpty
                  ? Icons.playlist_add_check_rounded
                  : Icons.playlist_add_rounded,
              label: 'List',
              color: context.colors.secondary,
              isActive: _data.myListsContainingShow.isNotEmpty,
              isLoading: _data.listsContainingShowLoading,
              onTap: _data.updatingAction != null
                  ? null
                  : _flow.showAddToListSheet,
            ),
          ),
      ])),
    );
  }

  Widget _buildListsSection(BuildContext context) {
    final lists = _data.myListsContainingShow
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

    return MediaListsSection(
      ownLists: lists,
      friendLists: const [],
      loading: _data.listsContainingShowLoading,
      itemLabel: 'titles',
      onEdit: _flow.showAddToListSheet,
      onSeeAll: () => context.push('/movie-lists'),
      onOpenList: (item) => context.push(
        '/movie-lists/${item.id}'
        '?name=${Uri.encodeComponent(item.name)}'
        '&owner=${Uri.encodeComponent(item.ownerId ?? '')}',
      ),
    );
  }

  Widget _statusActionItem({
    required IconData icon,
    required String label,
    String? badge,
    required Color color,
    required bool isActive,
    required bool isLoading,
    required VoidCallback? onTap,
  }) {
    return MediaDetailAction(
        compact: true,
        icon: icon,
        label: label,
        badge: badge,
        isActive: isActive,
        isLoading: isLoading,
        onTap: onTap == null
            ? null
            : () {
                context.read<AnalyticsController?>()?.detailActionTapped(
                    contentType: 'show', action: label.toLowerCase());
                onTap();
              });
  }

  Widget _buildProgressSection(TvShow show) {
    if (!_data.loadedDetails.contains('episodes') &&
        (_data.detailsLoading || _data.detailErrors.contains('episodes'))) {
      return _episodeLoadingState();
    }
    final total = show.resolvedEpisodeCount;
    final watched = _watchedEpisodeCount(show).clamp(0, total == 0 ? 0 : total);
    final percent = total == 0 ? 0.0 : watched / total;
    final complete = total > 0 && watched >= total;
    final title = total == 0
        ? 'Episode progress unavailable'
        : complete
            ? 'All episodes watched'
            : 'Episode progress';
    final percentLabel = '${(percent * 100).round()}%';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(context, 'Your Progress'),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: _movieCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: context.colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          total == 0
                              ? 'Episode progress is not available yet'
                              : '$watched of $total episodes watched',
                          style: TextStyle(
                            color: context.colors.medium,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  FlixiePill.label(label: Text(percentLabel)),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : percent,
                  minHeight: 5,
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  valueColor: AlwaysStoppedAnimation(context.colors.success),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  int _watchedEpisodeCount(TvShow show) {
    if ((show.watchedEpisodeCount ?? 0) > 0) return show.watchedEpisodeCount!;
    final watchedFromEpisodes =
        show.episodes.where((episode) => episode.watched).length;
    if (watchedFromEpisodes > 0) return watchedFromEpisodes;
    return show.seasons.fold<int>(
      0,
      (total, season) => total + season.watchedEpisodeCount,
    );
  }
}

class _ShowTabsHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _ShowTabsHeaderDelegate(
      {required this.selected,
      required this.onSelected,
      this.reviewCount,
      required this.onReviewsVisible,
      required this.generation});
  final VoidCallback? onReviewsVisible;
  final int generation;

  final int? reviewCount;
  final _ShowDetailTab selected;
  final ValueChanged<_ShowDetailTab> onSelected;

  @override
  double get minExtent => 62;
  @override
  double get maxExtent => 62;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    const labels = {
      _ShowDetailTab.overview: 'Overview',
      _ShowDetailTab.episodes: 'Episodes',
      _ShowDetailTab.ratings: 'Ratings',
      _ShowDetailTab.reviews: 'Reviews',
      _ShowDetailTab.activity: 'My Activity',
    };
    return ColoredBox(
      color: context.colors.background,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: BoxDecoration(
          border:
              Border(bottom: BorderSide(color: context.colors.tabBarBorder)),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.zero,
          children: labels.entries.map((entry) {
            final active = entry.key == selected;
            return InkWell(
              onTap: () => onSelected(entry.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  border: Border(
                      bottom: BorderSide(
                          color: active
                              ? context.colors.primaryText
                              : Colors.transparent,
                          width: 3)),
                ),
                child: Semantics(
                    selected: active,
                    button: true,
                    child: entry.key == _ShowDetailTab.reviews
                        ? ReviewCountLabel(
                            key: ValueKey(generation),
                            onVisible: onReviewsVisible,
                            count: reviewCount,
                            style: TextStyle(
                                color: active
                                    ? context.colors.textPrimary
                                    : context.colors.light,
                                fontWeight:
                                    active ? FontWeight.w800 : FontWeight.w500))
                        : Text(entry.value,
                            style: TextStyle(
                              color: active
                                  ? context.colors.textPrimary
                                  : context.colors.light,
                              fontWeight:
                                  active ? FontWeight.w800 : FontWeight.w500,
                            ))),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _ShowTabsHeaderDelegate oldDelegate) =>
      oldDelegate.generation != generation ||
      oldDelegate.selected != selected ||
      oldDelegate.onReviewsVisible != onReviewsVisible ||
      oldDelegate.reviewCount != reviewCount;
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: context.colors.danger, size: 44),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.colors.light),
            ),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
