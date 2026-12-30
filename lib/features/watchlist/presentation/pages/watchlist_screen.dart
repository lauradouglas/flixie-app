import 'package:flixie_app/features/close_friends/presentation/pages/recommendations_page.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/close_friends_sheet.dart';
import 'package:flixie_app/features/close_friends/presentation/controllers/close_friends_controller.dart';
import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';
import 'package:flixie_app/features/saved_for_us/presentation/pages/saved_for_us_page.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/recommendation_filter_button.dart';
import 'package:flixie_app/features/movies/presentation/pages/watch_history_screen.dart';
import '../widgets/watchlist_library_switch.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import '../../models/watchlist_filters.dart';
import '../../models/watchlist_opportunity.dart';
import '../controllers/watchlist_opportunity_controller.dart';
import '../widgets/watchlist_opportunity_shortcuts.dart';
import '../widgets/watch_soon_section.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import '../widgets/guest_picks_recovery_button.dart';
import '../widgets/watchlist_tablet_gallery.dart';
import 'dart:async';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/app/theme/flixie_typography.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/navigation/tab_refresh_controller.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/core/widgets/flixie_page.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/features/settings/presentation/pages/settings_screen.dart'
    show showSettingsEditDetailsSheet;
import 'package:flixie_app/features/watchlist/domain/release_status.dart';
import 'package:flixie_app/features/watchlist/domain/tonight_filters.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/filter_sheet.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/tonight_filters_panel.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watchlist_navigation_button.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

import '../../models/watchlist_show_entry.dart';
import '../controllers/watchlist_controller.dart';
import '../watchlist_action_flow.dart';
import '../widgets/watchlist_movie_row.dart';
import '../widgets/watchlist_help_sheet.dart';
import 'package:flixie_app/features/settings/presentation/widgets/watch_providers_sheet.dart';
import 'package:flixie_app/features/offline_library/presentation/offline_library_screen.dart';

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({
    super.key,
    this.availableOn,
    this.embedded = false,
    this.showWatched = false,
    this.onViewChanged,
  });
  final String? availableOn;
  final bool embedded;
  final bool showWatched;
  final ValueChanged<bool>? onViewChanged;

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen>
    with WidgetsBindingObserver {
  final _tonightPanelKey = GlobalKey();
  late bool _showWatched;
  late bool _historyOpened;

  void _selectView(bool watched) {
    if (_showWatched == watched) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _showWatched = watched;
      _historyOpened |= watched;
    });
    widget.onViewChanged?.call(watched);
  }

  void _clearFilters() {
    _activeOpportunity = null;
    _searchController.clear();
    _watchlist.clearFilters();
  }

  final TextEditingController _searchController = TextEditingController();

  WatchlistActionFlow get _actions =>
      WatchlistActionFlow(context: context, watchlist: _watchlist);

  late final WatchlistController _watchlist;
  CloseFriendsController? _recommendations;
  String? _inboxOwner;
  final _opportunities = WatchlistOpportunityController();
  WatchlistOpportunityKind? _activeOpportunity;
  String? _opportunityOwner;
  AuthProvider? _authProvider;
  bool _helpShowing = false;

  Future<void> _showHelp() async {
    if (_helpShowing) return;
    final auth = context.read<AuthProvider>();
    final owner = auth.dbUser?.id;
    if (owner == null) return;
    _helpShowing = true;
    try {
      final action = await showWatchlistHelpSheet(context,
          hasSavedTitles: _watchlist.allWatchlist.isNotEmpty ||
              _watchlist.allShowWatchlist.isNotEmpty,
          hasServices: (auth.cachedUserWatchProviderIds ??
                  _watchlist.userWatchProviderIds)
              .isNotEmpty);
      if (!mounted ||
          !identical(context.read<AuthProvider>(), auth) ||
          auth.dbUser?.id != owner) {
        return;
      }
      switch (action) {
        case WatchlistHelpAction.services:
          if ((auth.cachedUserWatchProviderIds ??
                  _watchlist.userWatchProviderIds)
              .isEmpty) {
            await showWatchProvidersSetup(context);
            if (!mounted ||
                !identical(context.read<AuthProvider>(), auth) ||
                auth.dbUser?.id != owner) {
              return;
            }
          }
          final services = auth.cachedUserWatchProviderIds ??
              _watchlist.userWatchProviderIds;
          if (services.isNotEmpty) {
            _clearFilters();
            _watchlist.setProviders(
                _watchlist.savedProviders, services, true, false);
          }
        case WatchlistHelpAction.filters:
          _openFilterSheet();
        case WatchlistHelpAction.addFilm:
          await _actions.addMovie();
        case null:
          break;
      }
    } finally {
      _helpShowing = false;
    }
  }

  @override
  void initState() {
    super.initState();
    _showWatched = widget.showWatched;
    _historyOpened = _showWatched;
    _authProvider = context.read<AuthProvider>();
    _watchlist = WatchlistController(
      auth: _authProvider!,
      scheduleAfterFrame: (callback) =>
          WidgetsBinding.instance.addPostFrameCallback((_) => callback()),
    );
    _opportunities.addListener(_onOpportunitiesChanged);
    _watchlist.addListener(_onWatchlistChanged);
    _recommendations = context.read<CloseFriendsController?>();
    _recommendations?.addListener(_syncRecommendations);
    _authProvider!.addListener(_watchlist.onUserChanged);
    WidgetsBinding.instance.addObserver(this);
    TabRefreshController.watchlist.addListener(_refreshSaved);
    _watchlist.loadWatchlist();
    if (widget.availableOn != null) {
      unawaited(_watchlist.setAvailabilityDate(widget.availableOn));
    }
    _searchController.addListener(_onSearchChanged);
  }

  void _onWatchlistChanged() {
    final auth = context.read<AuthProvider>();
    if (_opportunityOwner != auth.dbUser?.id) {
      _opportunityOwner = auth.dbUser?.id;
      _activeOpportunity = null;
    }
    _opportunities.sync(
        auth.dbUser?.id,
        _watchlist.movieIds,
        auth.dbUser?.watchProviderRegion ?? 'GB',
        auth.cachedUserWatchProviderIds);
    if (mounted) setState(() {});
  }

  void _syncRecommendations() {
    final selected = _watchlist.filters.recommendations;
    final source = _recommendations;
    if (selected == null || source == null) return;
    final titles = source.recommendedTitles(selected.senderId);
    if (source.inboxLoaded && titles.isEmpty) {
      _watchlist.updateFilters((filters) => filters.recommendations = null);
      return;
    }
    if (setEquals(titles, selected.titles)) return;
    _watchlist.updateFilters((filters) {
      filters.recommendations = RecommendationFilter(selected.senderId, titles);
    });
  }

  void _refreshSaved() {
    _watchlist.refreshWatchlist();
    _recommendations?.loadInbox(refresh: true);
    context.read<SavedForUsController?>()?.load();
  }

  void _onOpportunitiesChanged() {
    if (!mounted) return;
    final kind = _activeOpportunity;
    if (kind != null) {
      _watchlist.updateFilters((filters) {
        filters.opportunityMovieIds = _opportunities.matching(kind);
      });
    }
    setState(() {});
  }

  void _selectOpportunity(WatchlistOpportunityKind? kind) {
    _clearFilters();
    _activeOpportunity = kind;
    if (kind != null) {
      _watchlist.updateFilters((filters) {
        filters.media = 1;
        filters.opportunityMovieIds = _opportunities.matching(kind);
      });
      unawaited(_opportunities.ensureLoaded());
    }
    setState(() {});
  }

  @override
  void didUpdateWidget(covariant WatchlistScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showWatched != widget.showWatched) {
      _showWatched = widget.showWatched;
      _historyOpened |= _showWatched;
    }
    if (oldWidget.availableOn != widget.availableOn) {
      unawaited(_watchlist.setAvailabilityDate(widget.availableOn));
    }
  }

  String get _availabilityLabel {
    final date = DateTime.tryParse(_watchlist.availabilityDate ?? '');
    if (date == null) return 'Newly available films';
    final now = DateTime.now();
    return date.year == now.year &&
            date.month == now.month &&
            date.day == now.day
        ? 'Newly available today'
        : 'Newly available · ${DateFormat.yMMMd().format(date)}';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.read<AuthProvider>();
    if (!identical(auth, _authProvider)) {
      _authProvider?.removeListener(_watchlist.onUserChanged);
      _authProvider = auth;
      _authProvider!.addListener(_watchlist.onUserChanged);
      _watchlist.bindAuth(auth);
    }
  }

  void _onSearchChanged() => _watchlist.setSearchQuery(_searchController.text);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        TickerMode.valuesOf(context).enabled) {
      _watchlist.refreshWatchlist();
      _opportunities.refreshIfRequested();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    TabRefreshController.watchlist.removeListener(_refreshSaved);
    _recommendations?.removeListener(_syncRecommendations);
    _authProvider?.removeListener(_watchlist.onUserChanged);
    _watchlist.removeListener(_onWatchlistChanged);
    _watchlist.dispose();
    _opportunities.removeListener(_onOpportunitiesChanged);
    _opportunities.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openFilterSheet() async {
    final auth = context.read<AuthProvider>();
    final owner = auth.dbUser?.id;
    if (owner == null) return;
    final result = await showModalBottomSheet<WatchlistFilters>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: BoxConstraints(
        maxWidth: 560,
        maxHeight: MediaQuery.sizeOf(context).height * .92,
      ),
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      builder: (_) => AccountPromptGuard(
        owner: owner,
        child: ListenableBuilder(
          listenable: _watchlist,
          builder: (_, __) => WatchlistFilterSheet(
            genres: _watchlist.allGenres(),
            years: _watchlist.allYears(),
            initial: _watchlist.filters,
            watchlist: _recommendations?.owner == null ? null : _watchlist,
            countMatches: _watchlist.previewFilterCount,
          ),
        ),
      ),
    );
    if (!mounted ||
        result == null ||
        !identical(context.read<AuthProvider>(), auth) ||
        auth.dbUser?.id != owner) {
      return;
    }
    _watchlist.updateFilters((filters) => filters.applySortAndFilter(result));
  }

  Widget _buildStatsRow() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              if (_watchlist.hasSavedTitles)
                Text(
                    '${_watchlist.allWatchlist.length + _watchlist.allShowWatchlist.length} saved titles',
                    style: TextStyle(color: context.colors.light)),
              const GuestPicksRecoveryButton(),
            ]),
      );

  Future<void> _editPreferences() async {
    Navigator.of(context, rootNavigator: true).pop();
    await showSettingsEditDetailsSheet(context);
    if (mounted) _watchlist.loadWatchlist();
  }

  Widget _buildSortFilterRow({VoidCallback? onChange}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildCheckboxFilter(
                label: 'Friends watched',
                selected: _watchlist.filters.friendsOnly,
                onChanged: (value) {
                  _watchlist
                      .updateFilters((filters) => filters.friendsOnly = value);
                  onChange?.call();
                },
              ),
              TextButton.icon(
                  onPressed: _openFilterSheet,
                  icon: const Icon(Icons.tune),
                  label: Text(_watchlist.sortByLabel())),
              PopupMenuButton<int>(
                  tooltip: 'Viewing status',
                  onSelected: (value) {
                    _watchlist.updateFilters((filters) {
                      filters.tab = value;
                      if (value == 2) filters.release = null;
                    });
                  },
                  itemBuilder: (_) => const [
                        PopupMenuItem(
                            value: 0, child: Text('All viewing states')),
                        PopupMenuItem(value: 2, child: Text('Coming soon')),
                        PopupMenuItem(value: 3, child: Text('Watched'))
                      ],
                  child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(Icons.filter_list,
                          color: context.colors.light))),
              IconButton(
                  tooltip: 'Refresh watchlist',
                  onPressed: _watchlist.refreshWatchlist,
                  icon: const Icon(Icons.refresh_rounded)),
              if (_watchlist.filters.tab == 3)
                TextButton(
                    onPressed: _actions.clearWatchedMovies,
                    child: const Text('Clear watched films')),
              if (_watchlist.hasActiveFilters ||
                  _watchlist.filters.friendsOnly ||
                  _watchlist.filters.tab != 0)
                TextButton(
                    onPressed: _clearFilters,
                    child: const Text('Clear filters')),
            ]),
      );

  Widget _buildReleaseFilters() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Wrap(spacing: 8, runSpacing: 4, children: [
          for (final (status, label) in <(ReleaseStatus?, String)>[
            (null, 'All releases'),
            (ReleaseStatus.outNow, 'Out now'),
            (ReleaseStatus.comingSoon, 'Coming soon'),
          ])
            FlixiePill.choice(
              label: Text(label),
              selected: (_watchlist.filters.tab == 2
                      ? ReleaseStatus.comingSoon
                      : _watchlist.filters.release) ==
                  status,
              onSelected: (_) {
                _watchlist.updateFilters((filters) {
                  filters.release = status;
                  if (filters.tab == 2) filters.tab = 0;
                });
              },
            ),
        ]),
      );

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: TextField(
        controller: _searchController,
        style: TextStyle(color: context.colors.textPrimary, fontSize: 15),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search watchlist',
          hintStyle: TextStyle(color: context.colors.medium),
          prefixIcon: Icon(Icons.search_rounded,
              color: context.colors.medium, size: 21),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: Icon(Icons.close_rounded,
                      color: context.colors.medium, size: 20),
                  onPressed: () => _searchController.clear(),
                ),
          filled: true,
          fillColor: context.colors.surfaceElevated,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: FlixieColors.primary),
          ),
        ),
      ),
    );
  }

  Future<void> _watchlistOptions() async {
    final owner = _recommendations?.owner;
    if (owner == null) return;
    final action = await showFlixiePromptSheet<String>(
        context: context,
        builder: (sheet) => AccountPromptGuard(
            owner: owner,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ListTile(
                  leading: const Icon(Icons.people_outline),
                  title: const Text('Close Friends'),
                  onTap: () => Navigator.pop(sheet, 'friends')),
              ListTile(
                  leading: const Icon(Icons.help_outline),
                  title: const Text('Watchlist guide'),
                  onTap: () => Navigator.pop(sheet, 'guide')),
            ])));
    if (!mounted || owner != _recommendations?.owner) return;
    if (action == 'friends') await showCloseFriends(context);
    if (action == 'guide') _showHelp();
  }

  @override
  Widget build(BuildContext context) {
    final owner = context
        .select<CloseFriendsController?, String?>((state) => state?.owner);
    if (_showWatched ||
        !TickerMode.valuesOf(context).enabled ||
        owner == null) {
      _inboxOwner = null;
    } else if (_inboxOwner != owner) {
      _inboxOwner = owner;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _inboxOwner == owner) {
          _recommendations?.loadInbox(refresh: true);
          context.read<SavedForUsController?>()?.load();
        }
      });
    }
    return FlixiePageScaffold(
      backgroundColor: context.colors.background,
      adaptiveContent: true,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(children: [
              if (!widget.embedded) const WatchlistNavigationButton(),
              Expanded(
                child: WatchlistLibrarySwitch(
                    watched: _showWatched, onChanged: _selectView),
              ),
            ]),
          ),
          Expanded(
            child: IndexedStack(
              index: _showWatched ? 1 : 0,
              children: [
                Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Expanded(child: _buildStatsRow()),
                    const RecommendationsEntry(compact: true),
                    if (owner != null)
                      IconButton(
                        tooltip: 'Watchlist options',
                        icon: const Icon(Icons.more_horiz_rounded),
                        onPressed: _watchlistOptions,
                      )
                    else
                      IconButton(
                        key: const ValueKey('watchlist-help'),
                        tooltip: 'Watchlist guide',
                        icon: const Icon(Icons.help_outline_rounded),
                        onPressed: _showHelp,
                      ),
                    IconButton(
                      tooltip: 'Add film',
                      icon: const Icon(Icons.add_rounded),
                      onPressed:
                          _watchlist.hasSavedTitles ? _actions.addMovie : null,
                    ),
                    const SizedBox(width: 8),
                  ]),
                  Expanded(child: _buildSavedBody()),
                ]),
                if (_historyOpened)
                  WatchHistoryScreen(
                      embedded: true,
                      active:
                          _showWatched && TickerMode.valuesOf(context).enabled)
                else
                  const SizedBox.shrink(),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildSavedBody() => _watchlist.loading
      ? const ContentListSkeleton(label: 'Loading watchlist')
      : !_watchlist.hasSavedTitles && _watchlist.loadError != null
          ? Center(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_watchlist.loadError!, textAlign: TextAlign.center),
                    TextButton(
                        onPressed: _watchlist.refreshWatchlist,
                        child: const Text('Try again')),
                    const OfflineLibraryButton(),
                  ])))
          : _buildContent();

  Widget _buildContent() {
    final items = _watchlist.visibleItems;
    _watchlist.prepareEnrichment(items);
    final user = context.read<AuthProvider>().dbUser;
    final hasItems = _watchlist.allWatchlist.isNotEmpty ||
        _watchlist.allShowWatchlist.isNotEmpty;

    final header = <Widget>[
      if (context.watch<SavedForUsController?>()?.owner != null)
        const SavedForUsEntry(key: ValueKey('watchlist-view-shared')),
      if (_recommendations?.owner != null &&
          _watchlist.filters.recommendations != null)
        Align(
            alignment: Alignment.centerLeft,
            child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: RecommendationFilterButton(watchlist: _watchlist))),
      if (_watchlist.allWatchlist.isNotEmpty && !_watchlist.newlyAvailableOnly)
        WatchlistOpportunityShortcuts(
            controller: _opportunities,
            active: _activeOpportunity,
            onSelected: _selectOpportunity,
            onSetup: _editPreferences),
      if (_watchlist.availabilityDate != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildCheckboxFilter(
            label: _availabilityLabel,
            selected: _watchlist.newlyAvailableOnly,
            onChanged: _watchlist.setNewlyAvailableOnly,
          ),
        ),
      if (_watchlist.newlyAvailableOnly && _watchlist.loadingAvailability)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: ContentPlaceholder(
              label: 'Loading newly available films',
              style: ContentPlaceholderStyle.compact),
        ),
      if (_watchlist.newlyAvailableOnly && _watchlist.availabilityError != null)
        TextButton(
          onPressed: () =>
              _watchlist.setAvailabilityDate(_watchlist.availabilityDate),
          child: Text('${_watchlist.availabilityError} Retry'),
        ),
      if (_watchlist.loadError != null)
        TextButton(
            onPressed: _watchlist.refreshWatchlist,
            child: Text('${_watchlist.loadError} · Retry')),
      if (_watchlist.experienceError != null)
        TextButton(
            onPressed: _watchlist.retryExperience,
            child: Text('${_watchlist.experienceError} Retry')),
      if (_activeOpportunity == null)
        WatchSoonSection(onLog: (movie) {
          final item = _watchlist.allWatchlist
              .where((entry) => entry.movieId == movie.id)
              .firstOrNull;
          if (item != null) _actions.markAsWatched(item);
        }),
      _buildSearchBar(),
      if (hasItems)
        _buildHeaderPair(_buildMediaFilter(), _buildReleaseFilters(),
            firstWidth: 280)
      else
        _buildMediaFilter(),
      if (hasItems)
        TonightFiltersPanel(
          key: _tonightPanelKey,
          minutes: _watchlist.filters.maxRuntime,
          mood: _watchlist.filters.mood,
          avoid: _watchlist.filters.avoid,
          genre: _watchlist.filters.genre,
          genres: _watchlist.allGenres(),
          onGenre: (genre) => _watchlist.updateFilters((filters) {
            filters.genre = genre;
            filters.findingToday = false;
            filters.request = '';
            filters.mood = WatchlistMood.any;
            filters.avoid = {};
          }),
          providers: {
            for (final p in [
              ..._watchlist.savedProviders,
              ..._watchlist.searchProviders
            ])
              p.id: p
          }.values.toList(),
          selectedProviders:
              _watchlist.filters.providerIds ?? _watchlist.userWatchProviderIds,
          savedProviderIds: _watchlist.userWatchProviderIds,
          servicesOnly: _watchlist.filters.servicesOnly,
          rentals: _watchlist.filters.includeRentals,
          count: items.length,
          region: user?.watchProviderRegion ?? 'GB',
          loading: _watchlist.experienceLoading ||
              _watchlist.filters.servicesOnly &&
                  (_watchlist.loadingWatchProviderAvailability ||
                      _watchlist.loadingShowWatchProviderAvailability),
          onTime: (value) => _watchlist.updateFilters((filters) {
            filters.maxRuntime = value;
          }),
          onMood: (value) => _watchlist.updateFilters((filters) {
            filters.mood = value;
          }),
          onServices: _watchlist.setProviders,
          onSort: _openFilterSheet,
          sortLabel: _watchlist.usesExperience && !_watchlist.comingSoonOnly
              ? 'Best fit'
              : _watchlist.sortByLabel(),
          onMore: () => showModalBottomSheet<void>(
              context: context,
              useRootNavigator: true,
              useSafeArea: true,
              isScrollControlled: true,
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * .8),
              builder: (context) => SingleChildScrollView(
                  child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text('More watchlist filters',
                            style: Theme.of(context).textTheme.titleLarge),
                        StatefulBuilder(
                            builder: (context, update) => _buildSortFilterRow(
                                onChange: () => update(() {}))),
                      ])))),
          onClear: _clearFilters,
          onPick: () => _pickFromTonight(items),
        ),
      if (_watchlist.usesExperience &&
          !_watchlist.experienceLoading &&
          _watchlist.experienceMessage != null)
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(_watchlist.experienceMessage!)),
      if (_watchlist.usesExperience &&
          !_watchlist.experienceLoading &&
          items.isEmpty &&
          (_watchlist.filters.avoid.isNotEmpty ||
              _watchlist.hasUncheckedExclusions))
        const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
                'Some titles were left out because we couldn’t check the content you want to avoid.')),
      if (_watchlist.filters.friendsOnly &&
          (_watchlist.loadingFriends || _watchlist.hasPendingEnrichment))
        const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: ContentPlaceholder(
                label: 'Loading friends',
                style: ContentPlaceholderStyle.compact)),
      if (_watchlist.filters.friendsOnly &&
          !_watchlist.loadingFriends &&
          !_watchlist.hasPendingEnrichment &&
          _watchlist.missingFriendResults)
        TextButton(
            onPressed: () {
              _watchlist.resetEnrichment();
              _watchlist.filterWatchlist();
            },
            child: const Text('Some friends couldn’t load · Retry')),
      if ((_watchlist.filters.tab == 1 || _watchlist.filters.servicesOnly) &&
          !_watchlist.loadingWatchProviderAvailability &&
          !_watchlist.loadingShowWatchProviderAvailability &&
          !_watchlist.hasPendingEnrichment &&
          _watchlist.missingProviderResults)
        TextButton(
            onPressed: () {
              _watchlist.resetEnrichment();
              _watchlist.filterWatchlist();
            },
            child: const Text('Some availability couldn’t load · Retry')),
    ];

    if (items.isEmpty) {
      if ((_activeOpportunity != null && _opportunities.loading) ||
          _watchlist.experienceLoading ||
          (_watchlist.filters.tab == 1 &&
              (_watchlist.loadingWatchProviderAvailability ||
                  _watchlist.loadingShowWatchProviderAvailability))) {
        return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
          ...header,
          const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: ContentPlaceholder(
                  label: 'Loading watchlist picks', rows: 3)),
        ]);
      }
      final emptyLabel = _activeOpportunity != null
          ? !_opportunities.complete(_activeOpportunity!)
              ? 'Some updates couldn’t load. Retry above or view all saved titles.'
              : 'No saved films match ${_activeOpportunity!.label.toLowerCase()}.'
          : _watchlist.newlyAvailableOnly
              ? _watchlist.loadingAvailability
                  ? 'Loading newly available films…'
                  : _watchlist.availabilityError != null
                      ? 'Newly available films couldn’t load'
                      : 'No newly available films match this view'
              : _watchlist.experienceLoading
                  ? 'Finding your picks…'
                  : _watchlist.experienceError != null
                      ? 'Your picks couldn’t load'
                      : _watchlist.usesExperience
                          ? 'Nothing fits all of this yet. Try a different description or adjust your filters.'
                          : switch (_watchlist.filters.tab) {
                              1 => _watchlist
                                          .loadingWatchProviderAvailability ||
                                      _watchlist
                                          .loadingShowWatchProviderAvailability
                                  ? 'Checking your providers...'
                                  : 'Nothing you can watch right now',
                              2 => 'No upcoming titles in your watchlist',
                              3 => 'No watched films in your watchlist',
                              _ => hasItems || _searchController.text.isNotEmpty
                                  ? 'No watchlist matches'
                                  : 'Your watchlist is empty',
                            };
      return ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          ...header,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _watchlist.filters.tab == 3
                        ? Icons.check_circle_outline
                        : _watchlist.filters.tab == 1
                            ? Icons.play_circle_outline_rounded
                            : Icons.movie_outlined,
                    size: 64,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    emptyLabel,
                    style: const TextStyle(color: Colors.grey, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  if (hasItems)
                    TextButton(
                        onPressed: _clearFilters,
                        child: const Text('Clear filters')),
                  if (_watchlist.filters.tab == 0 &&
                      _searchController.text.isEmpty &&
                      !hasItems) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Add films or shows to start building your watchlist',
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    }

    Widget buildItem(BuildContext context, int itemIndex, bool gallery) {
      final pageStart = (itemIndex ~/ 20) * 20;
      _watchlist.scheduleEnrichment(
          items.skip(pageStart).take(itemIndex % 20 >= 15 ? 40 : 20));
      final item = items[itemIndex];
      final opportunity =
          item is WatchlistMovie ? _opportunities.items[item.movieId] : null;
      final reason = opportunity == null || _activeOpportunity == null
          ? null
          : switch (_activeOpportunity!) {
              WatchlistOpportunityKind.newOnServices =>
                'New on ${opportunity.recentProviders.join(', ')}',
              WatchlistOpportunityKind.onServices =>
                'Included on ${opportunity.providers.join(', ')}',
              WatchlistOpportunityKind.cinema => opportunity.cinemaDate == null
                  ? null
                  : 'Cinema release · ${DateFormat.yMMMd().format(DateTime.parse(opportunity.cinemaDate!))}',
            };
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (reason != null)
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(reason,
                  style: TextStyle(color: context.colors.primaryText))),
        if (_watchlist.usesExperience &&
            _watchlist.experienceFits[_watchlist.experienceKey(item)] != null)
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(_watchlist
                  .experienceFits[_watchlist.experienceKey(item)]!.reasons
                  .join(' · '))),
        item is WatchlistMovie
            ? _buildWatchlistRow(item, gallery: gallery)
            : _buildShowWatchlistRow(item as WatchlistShowEntry,
                gallery: gallery),
      ]);
    }

    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth >= 700 &&
          MediaQuery.textScalerOf(context).scale(1) <= 1.4) {
        return WatchlistTabletGallery(
            header: header,
            itemCount: items.length,
            itemBuilder: (context, index) => buildItem(context, index, true));
      }
      return ListView.separated(
        key: const ValueKey('watchlist-cards'),
        padding: const EdgeInsets.only(bottom: 20),
        itemCount: header.length + items.length,
        separatorBuilder: (context, index) => index < header.length
            ? const SizedBox.shrink()
            : Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: Theme.of(context).brightness == Brightness.light
                      ? context.colors.textPrimary.withValues(alpha: .2)
                      : context.colors.tabBarBorder,
                )),
        itemBuilder: (context, index) => index < header.length
            ? header[index]
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: buildItem(context, index - header.length, false)),
      );
    });
  }

  Widget _buildHeaderPair(Widget first, Widget second,
          {required double firstWidth}) =>
      LayoutBuilder(builder: (context, constraints) {
        if (constraints.maxWidth >= 900 &&
            MediaQuery.textScalerOf(context).scale(1) <= 1.4) {
          return Row(children: [
            SizedBox(width: firstWidth, child: first),
            Expanded(child: second),
          ]);
        }
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, second]);
      });

  Future<void> _pickFromTonight(List<Object> items) async {
    if (items.isEmpty) return;
    final item = _watchlist.usesExperience
        ? items.first
        : items[Random().nextInt(items.length)];
    final movie = item is WatchlistMovie ? item : null;
    final show = item is WatchlistShowEntry ? item : null;
    final title = movie?.movie?.title ?? show!.title;
    final runtime = movie?.movie?.runtime ?? show?.runtime;
    await showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .8),
        builder: (sheetContext) => SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tonight’s pick',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Text(title, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 12),
                  Text([
                    if (runtime != null && runtime > 0)
                      '$runtime min${show != null ? ' per episode (estimated)' : ''}',
                    if (_watchlist.filters.mood != WatchlistMood.any)
                      ...(_watchlist
                              .experienceFits[_watchlist.experienceKey(item)]
                              ?.reasons ??
                          []),
                    _watchlist.usesExperience
                        ? 'Best available fit from ${items.length} matching titles'
                        : 'Randomly chosen from your ${items.length} matching titles'
                  ].join(' · ')),
                  const SizedBox(height: 20),
                  FilledButton(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        context.push(movie != null
                            ? '/movies/${movie.movieId}'
                            : '/shows/${show!.showId}');
                      },
                      child: const Text('View watch options')),
                ])));
  }

  Widget _buildCheckboxFilter({
    required String label,
    required bool selected,
    required ValueChanged<bool> onChanged,
  }) =>
      Semantics(
        label: label,
        checked: selected,
        onTap: () => onChanged(!selected),
        excludeSemantics: true,
        child: InkWell(
          onTap: () => onChanged(!selected),
          borderRadius: BorderRadius.circular(4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IgnorePointer(
                  child: Checkbox(
                    value: selected,
                    onChanged: (value) => onChanged(value ?? false),
                    activeColor: FlixieColors.primary,
                    checkColor: Colors.white,
                    side: BorderSide(color: context.colors.light),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(3)),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(label,
                        style: TextStyle(
                          fontFamily: FlixieTypography.fontFamily,
                          fontSize: 13,
                          color: selected
                              ? context.colors.white
                              : context.colors.light,
                        )),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _buildMediaFilter() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
                bottom: BorderSide(
                    color: context.colors.light.withValues(alpha: .2))),
          ),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(spacing: 16, children: [
              for (final (index, label) in ['All', 'Films', 'Shows'].indexed)
                Semantics(
                  selected: _watchlist.filters.media == index,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                          bottom: BorderSide(
                        color: _watchlist.filters.media == index
                            ? context.colors.primaryText
                            : Colors.transparent,
                        width: 3,
                      )),
                    ),
                    child: TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: _watchlist.filters.media == index
                            ? context.colors.white
                            : context.colors.light,
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 12),
                        shape: const RoundedRectangleBorder(),
                        textStyle: TextStyle(
                          fontFamily: FlixieTypography.fontFamily,
                          fontSize: 15,
                          fontWeight: _watchlist.filters.media == index
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      onPressed: () => _watchlist
                          .updateFilters((filters) => filters.media = index),
                      child: Text(label),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      );

  Widget _buildWatchlistRow(WatchlistMovie item, {bool gallery = false}) {
    final isWatched = _watchlist.isMovieWatched(item.movieId);
    final pending =
        !_watchlist.completedEnrichment.contains('movie:${item.movieId}');
    final isLoadingProviders =
        pending && !_watchlist.movieWatchProviders.containsKey(item.movieId);
    final providers =
        _watchlist.movieWatchProviders[item.movieId] ?? const <WatchProvider>[];
    final canWatchNow = _watchlist.isAvailableOnUserProviders(item.movieId);
    return WatchlistMovieRow(
      posterGallery: gallery,
      watchlistItem: item,
      isWatched: isWatched,
      availableProviders: providers,
      userWatchProviderIds: _watchlist.filters.servicesOnly
          ? (_watchlist.filters.providerIds ?? _watchlist.userWatchProviderIds)
          : _watchlist.userWatchProviderIds,
      userWatchProviderMatchKeys: _watchlist.filters.servicesOnly
          ? [..._watchlist.savedProviders, ..._watchlist.searchProviders]
              .where((p) => (_watchlist.filters.providerIds ??
                      _watchlist.userWatchProviderIds)
                  .contains(p.id))
              .map((p) => p.matchKey)
              .toSet()
          : _watchlist.userWatchProviderMatchKeys,
      canWatchNow: canWatchNow,
      isLoadingProviders: isLoadingProviders,
      providersFailed: !isLoadingProviders &&
          !_watchlist.movieWatchProviders.containsKey(item.movieId),
      region: context.read<AuthProvider>().dbUser?.watchProviderRegion ?? 'GB',
      onEditPreferences: _editPreferences,
      onRetryProviders: () => _watchlist.retryEnrichment(item),
      isLoadingFriends: pending &&
          !_watchlist.recommendationsByMovieId.containsKey(item.movieId),
      friendsFailed: !pending &&
          !_watchlist.recommendationsByMovieId.containsKey(item.movieId),
      onRetryFriends: () => _watchlist.retryEnrichment(item),
      recommendations:
          _watchlist.recommendationsByMovieId[item.movieId] ?? const [],
      onTap: () {
        final date =
            _watchlist.newlyAvailableOnly ? _watchlist.availabilityDate : null;
        if (date != null) {
          unawaited(context
                  .read<AnalyticsController?>()
                  ?.availabilityDigestMovieOpened(item.movieId, date) ??
              Future<void>.value());
        }
        context.push(
            movieDetailPath(
              item.movieId,
              source: DetailSource.watchlist,
            ),
            extra: {
              'title': item.movie?.title,
              'poster': item.movie?.posterPath
            });
      },
      onMarkAsWatched: () => _actions.markAsWatched(item),
      onAddToFavourites: () => _actions.addToFavourites(item),
      onAddToList: () => _actions.addToList(item),
      onRequestToWatch: () => _actions.requestWatch(item),
      onRemove: () => _actions.removeMovie(item),
    );
  }

  Widget _buildShowWatchlistRow(WatchlistShowEntry item,
      {bool gallery = false}) {
    void details() => context.push(
        showDetailPath(item.showId, source: DetailSource.watchlist),
        extra: {'title': item.title, 'poster': item.posterPath});
    return WatchlistMovieRow(
      posterGallery: gallery,
      isShow: true,
      watchlistItem: WatchlistMovie(
          id: 'show-${item.showId}',
          userId: '',
          movieId: item.showId,
          createdAt: item.createdAt,
          movie: WatchlistMovieDetails(
              id: item.showId,
              title: item.title,
              posterPath: item.posterPath,
              releaseDate: item.firstAirDate)),
      metadataOverride: [
        if (item.firstAirDate?.isNotEmpty == true)
          item.firstAirDate!.split('-').first,
        if (item.runtime != null && item.runtime! > 0)
          '${item.runtime} min / episode (est.)',
        if (item.numberOfSeasons != null)
          '${item.numberOfSeasons} seasons'
        else if (item.numberOfEpisodes != null)
          '${item.numberOfEpisodes} episodes',
        if (item.status?.isNotEmpty == true) item.status!,
        if (item.watched) 'Watched'
      ].join(' · '),
      isWatched: item.watched,
      onTap: details,
      onMarkAsWatched: details,
      onRemove: () => _actions.removeShow(item),
      availableProviders:
          _watchlist.showWatchProviders[item.showId] ?? const [],
      userWatchProviderIds: _watchlist.filters.servicesOnly
          ? (_watchlist.filters.providerIds ?? _watchlist.userWatchProviderIds)
          : _watchlist.userWatchProviderIds,
      userWatchProviderMatchKeys: _watchlist.filters.servicesOnly
          ? [..._watchlist.savedProviders, ..._watchlist.searchProviders]
              .where((p) => (_watchlist.filters.providerIds ??
                      _watchlist.userWatchProviderIds)
                  .contains(p.id))
              .map((p) => p.matchKey)
              .toSet()
          : _watchlist.userWatchProviderMatchKeys,
      region: context.read<AuthProvider>().dbUser?.watchProviderRegion ?? 'GB',
      isLoadingProviders:
          !_watchlist.completedEnrichment.contains('show:${item.showId}') &&
              !_watchlist.showWatchProviders.containsKey(item.showId),
      providersFailed:
          _watchlist.completedEnrichment.contains('show:${item.showId}') &&
              !_watchlist.showWatchProviders.containsKey(item.showId),
      onEditPreferences: _editPreferences,
      onRetryProviders: () => _watchlist.retryEnrichment(item),
      recommendations: _watchlist.friendsByShowId[item.showId] ?? const [],
      isLoadingFriends:
          !_watchlist.completedEnrichment.contains('show:${item.showId}') &&
              !_watchlist.friendsByShowId.containsKey(item.showId),
      friendsFailed:
          _watchlist.completedEnrichment.contains('show:${item.showId}') &&
              !_watchlist.friendsByShowId.containsKey(item.showId),
      onRetryFriends: () => _watchlist.retryEnrichment(item),
    );
  }
}
