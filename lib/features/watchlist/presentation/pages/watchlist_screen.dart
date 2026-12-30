import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/features/saved_for_us/presentation/pair_actions.dart';
import '../widgets/watchlist_pick_sheet.dart';
import '../watchlist_selection.dart';
import 'package:flixie_app/features/movies/presentation/pages/watch_history_screen.dart';
import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';
import 'package:flixie_app/features/saved_for_us/presentation/pages/saved_for_us_page.dart';
import 'package:flixie_app/features/close_friends/presentation/controllers/close_friends_controller.dart';
import 'package:flixie_app/features/close_friends/presentation/pages/recommendations_page.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/close_friends_sheet.dart';
import '../widgets/watchlist_library_switch.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import '../../models/watchlist_filters.dart';
import '../../models/watchlist_opportunity.dart';
import '../controllers/watchlist_opportunity_controller.dart';
import '../widgets/watch_soon_rail.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import '../widgets/guest_picks_recovery_button.dart';
import '../widgets/watchlist_tablet_gallery.dart';
import 'dart:async';
import 'package:flutter/foundation.dart' show setEquals;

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
import 'package:flixie_app/features/settings/presentation/pages/settings_screen.dart'
    show showSettingsEditDetailsSheet;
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
  late WatchlistView _view;
  bool get _showWatched => _view == WatchlistView.watched;
  late bool _historyOpened;

  void _selectView(WatchlistView view) {
    if (view == _view) return;
    final wasWatched = _showWatched;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _view = view;
      _historyOpened |= _showWatched;
    });
    if (view == WatchlistView.shared) {
      final pairs = context.read<SavedForUsController>();
      pairs.load(
          open: true,
          friendId:
              pairs.friends.where((p) => p.incoming > 0).firstOrNull?.user.id);
    }
    if (wasWatched != _showWatched) widget.onViewChanged?.call(_showWatched);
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
    _view = widget.showWatched ? WatchlistView.watched : WatchlistView.saved;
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
      if (_searchController.text.isNotEmpty && _watchlist.searchQuery.isEmpty) {
        _searchController.clear();
      }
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

  void _removeOpportunity() {
    _activeOpportunity = null;
    _watchlist.updateFilters((filters) {
      filters.opportunity = null;
      filters.opportunityMovieIds = null;
    });
  }

  @override
  void didUpdateWidget(covariant WatchlistScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showWatched != widget.showWatched) {
      if (widget.showWatched) {
        _view = WatchlistView.watched;
      } else if (_showWatched) {
        _view = WatchlistView.saved;
      }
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

  String? _inboxOwner;

  void _refreshSaved() {
    _watchlist.refreshWatchlist();
    context.read<CloseFriendsController?>()?.loadInbox(refresh: true);
    context
        .read<SavedForUsController?>()
        ?.load(open: _view == WatchlistView.shared);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        TickerMode.valuesOf(context).enabled) {
      _refreshSaved();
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
    FocusManager.instance.primaryFocus?.unfocus();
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
          listenable: Listenable.merge([_watchlist, _opportunities]),
          builder: (_, __) => WatchlistFilterSheet(
            library: _watchlist,
            opportunities: _opportunities,
            onSetup: _setupServices,
            genres: _watchlist.allGenres(),
            years: _watchlist.allYears(),
            initial: _watchlist.filters,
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
    _activeOpportunity = result.opportunity;
    _watchlist.updateFilters((filters) {
      filters.applySortAndFilter(result);
      filters.opportunityMovieIds = _activeOpportunity == null
          ? null
          : _opportunities.matching(_activeOpportunity!);
    });
    _syncRecommendations();
  }

  Future<void> _setupServices() async {
    final owner = _watchlist.user?.id;
    await showWatchProvidersSetup(context);
    if (mounted && owner == _watchlist.user?.id) _watchlist.loadWatchlist();
  }

  Future<void> _editPreferences() async {
    Navigator.of(context, rootNavigator: true).pop();
    await showSettingsEditDetailsSheet(context);
    if (mounted) _watchlist.loadWatchlist();
  }

  Future<void> _options() async {
    final owner = _watchlist.user?.id;
    if (owner == null) return;
    final choice = await showFlixiePromptSheet<String>(
        context: context,
        maxWidth: 520,
        builder: (sheet) {
          Widget action(String label, IconData icon) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(icon),
              title: Text(label),
              onTap: () => Navigator.pop(sheet, label));
          return AccountPromptGuard(
              owner: owner,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Watchlist options',
                        style: Theme.of(context).textTheme.titleLarge),
                    if (_recommendations != null)
                      action('Close Friends', Icons.people_outline),
                    action('My services', Icons.live_tv_outlined),
                    action('Refresh watchlist', Icons.refresh_rounded),
                    action('Watchlist guide', Icons.help_outline),
                  ]));
        });
    if (!mounted || owner != _watchlist.user?.id) return;
    switch (choice) {
      case 'Close Friends':
        await showCloseFriends(context);
      case 'My services':
        await _setupServices();
      case 'Refresh watchlist':
        _refreshSaved();
        unawaited(_opportunities.refreshIfRequested());
      case 'Watchlist guide':
        _selectView(WatchlistView.saved);
        await _showHelp();
    }
  }

  Widget _topBar(bool shared) {
    final pairs = context.watch<SavedForUsController?>();
    final sharedEnabled = pairs?.selected != null &&
        pairs?.busy == false &&
        pairs?.loading == false;
    return Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (!_showWatched || MediaQuery.sizeOf(context).height > 500)
            LayoutBuilder(builder: (context, box) {
              final compact = box.maxWidth < 330 ||
                  MediaQuery.textScalerOf(context).scale(14) > 19;
              return Row(children: [
                if (!widget.embedded) const WatchlistNavigationButton(),
                if (widget.embedded || !compact)
                  Expanded(
                      child: Align(
                          alignment: Alignment.centerLeft,
                          child: FlixieWordmark(fontSize: compact ? 26 : 30)))
                else
                  const Spacer(),
                if (compact)
                  IconButton(
                      tooltip: shared ? 'Save for us' : 'Add title',
                      onPressed: shared
                          ? (sharedEnabled
                              ? () => chooseSavedTitle(context)
                              : null)
                          : (_watchlist.hasSavedTitles
                              ? _actions.addMovie
                              : null),
                      icon: Icon(Icons.add, color: context.colors.primaryText))
                else
                  TextButton.icon(
                      style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4)),
                      onPressed: shared
                          ? (sharedEnabled
                              ? () => chooseSavedTitle(context)
                              : null)
                          : (_watchlist.hasSavedTitles
                              ? _actions.addMovie
                              : null),
                      icon: const Icon(Icons.add, size: 19),
                      label: Text(shared ? 'Save for us' : 'Add title')),
                if (!shared && !_showWatched)
                  const RecommendationsEntry(compact: true),
                IconButton(
                    onPressed: _options,
                    tooltip: 'Watchlist options',
                    icon: const Icon(Icons.more_horiz)),
              ]);
            }),
          WatchlistLibrarySwitch(
              view: _view,
              showShared: pairs?.owner != null,
              requests: pairs?.count ?? 0,
              onChanged: _selectView),
        ]));
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 15, 18, 4),
      child: Row(children: [
        Expanded(
            child: TextField(
          controller: _searchController,
          style: TextStyle(color: context.colors.textPrimary, fontSize: 15),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: MediaQuery.textScalerOf(context).scale(15) * 10 >
                    MediaQuery.sizeOf(context).width - 166
                ? 'Search'
                : 'Search watchlist',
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
        )),
        const SizedBox(width: 10),
        Badge.count(
            count: _watchlist.filters.activeCount,
            isLabelVisible: _watchlist.filters.activeCount > 0,
            backgroundColor: context.colors.primaryText,
            textColor: context.colors.background,
            child: IconButton.filled(
                tooltip: 'Sort and filter',
                onPressed: _openFilterSheet,
                style: IconButton.styleFrom(
                    minimumSize: const Size.square(50),
                    backgroundColor: context.colors.surfaceElevated,
                    foregroundColor: context.colors.primaryText,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14))),
                icon: const Icon(Icons.tune_rounded, size: 22))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final owner = context
        .select<CloseFriendsController?, String?>((state) => state?.owner);
    final active = !_showWatched && TickerMode.valuesOf(context).enabled;
    if (!active || owner == null) {
      _inboxOwner = null;
    } else if (_inboxOwner != owner) {
      _inboxOwner = owner;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _inboxOwner == owner) {
          context.read<CloseFriendsController?>()?.loadInbox(refresh: true);
          context
              .read<SavedForUsController?>()
              ?.load(open: _view == WatchlistView.shared);
        }
      });
    }

    final shared = _view == WatchlistView.shared;
    return FlixiePageScaffold(
        backgroundColor: context.colors.background,
        adaptiveContent: true,
        body: SafeArea(
            bottom: false,
            child: LayoutBuilder(builder: (context, box) {
              return Column(children: [
                if (box.maxHeight < 470 ||
                    MediaQuery.textScalerOf(context).scale(14) > 21)
                  ConstrainedBox(
                      constraints:
                          BoxConstraints(maxHeight: box.maxHeight * .5),
                      child: SingleChildScrollView(
                          primary: false, child: _topBar(shared)))
                else
                  _topBar(shared),
                Expanded(
                    child: IndexedStack(index: _view.index, children: [
                  _buildSavedBody(),
                  if (shared)
                    const SavedForUsPage(embedded: true)
                  else
                    const SizedBox.shrink(),
                  if (_historyOpened)
                    WatchHistoryScreen(
                        embedded: true,
                        active: _showWatched &&
                            TickerMode.valuesOf(context).enabled)
                  else
                    const SizedBox.shrink(),
                ]))
              ]);
            })));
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
    final hasItems = _watchlist.allWatchlist.isNotEmpty ||
        _watchlist.allShowWatchlist.isNotEmpty;

    final header = <Widget>[
      const GuestPicksRecoveryButton(),
      if (hasItems) _buildSearchBar(),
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
      if (hasItems &&
          _watchlist.filters.activeCount == 0 &&
          !_watchlist.newlyAvailableOnly &&
          _watchlist.filters.media == 0 &&
          _watchlist.searchQuery.isEmpty)
        WatchSoonRail(
            library: _watchlist,
            onLog: (movie) {
              final item = _watchlist.allWatchlist
                  .where((m) => m.movieId == movie.id)
                  .firstOrNull;
              if (item != null) _actions.markAsWatched(item);
            }),
      if (hasItems)
        TonightFiltersPanel(
            watchlist: _watchlist,
            opportunities: _opportunities,
            onClear: _clearFilters,
            onRemoveOpportunity: _removeOpportunity,
            onPick: _checking || !items.any(canPickTonight)
                ? null
                : _pickFromTonight),
      if (_watchlist.filters.tab == 3)
        TextButton(
            onPressed: _actions.clearWatchedMovies,
            child: const Text('Clear watched films')),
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

    // Keep the same scroll view and search field mounted through zero results.
    if (items.isEmpty) header.add(_buildEmptyState(hasItems));

    Widget buildItem(BuildContext context, int itemIndex) {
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
            ? _buildWatchlistRow(item)
            : _buildShowWatchlistRow(item as WatchlistShowEntry),
      ]);
    }

    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth >= 700 &&
          MediaQuery.textScalerOf(context).scale(1) <= 1.4) {
        return WatchlistTabletGallery(
            header: header,
            itemCount: items.length,
            itemBuilder: (context, index) => buildItem(context, index));
      }
      return ListView.separated(
        key: const ValueKey('watchlist-cards'),
        padding: const EdgeInsets.only(bottom: 20),
        itemCount: header.length + items.length,
        separatorBuilder: (context, index) => index < header.length
            ? const SizedBox.shrink()
            : Divider(
                height: 5,
                thickness: 1,
                indent: 16,
                endIndent: 16,
                color: Theme.of(context).brightness == Brightness.light
                    ? context.colors.textPrimary.withValues(alpha: .2)
                    : context.colors.tabBarBorder,
              ),
        itemBuilder: (context, index) => index < header.length
            ? header[index]
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: buildItem(context, index - header.length)),
      );
    });
  }

  Widget _buildEmptyState(bool hasItems) {
    if (_checking ||
        _watchlist.experienceLoading ||
        (_watchlist.filters.tab == 1 &&
            (_watchlist.loadingWatchProviderAvailability ||
                _watchlist.loadingShowWatchProviderAvailability))) {
      return const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: ContentPlaceholder(label: 'Loading watchlist picks', rows: 3));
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
                            1 => _watchlist.loadingWatchProviderAvailability ||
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!hasItems)
              Image.asset('assets/icon/community_pips/pip-cosy-movie-night.png',
                  width: 114, height: 114, fit: BoxFit.contain)
            else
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
                  onPressed: _clearFilters, child: const Text('Clear filters')),
            if (_watchlist.filters.tab == 0 &&
                _searchController.text.isEmpty &&
                !hasItems) ...[
              const SizedBox(height: 8),
              const Text(
                'Add films or shows to start building your watchlist',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                  onPressed: _actions.addMovie,
                  icon: const Icon(Icons.add),
                  label: const Text('Add your first title')),
            ],
          ],
        ),
      ),
    );
  }

  bool get _checking =>
      (_activeOpportunity != null && _opportunities.loading) ||
      (_watchlist.filters.servicesOnly || _watchlist.filters.friendsOnly) &&
          _watchlist.hasPendingEnrichment ||
      _watchlist.experienceLoading ||
      _watchlist.loadingAvailability;

  Future<void> _pickFromTonight() async {
    final owner = _watchlist.user?.id;
    final pick = await pickFromWatchlist(context, _watchlist);
    if (!mounted || pick == null || _watchlist.user?.id != owner) return;
    if (pick is WatchlistMovie) {
      context.push(
          movieDetailPath(pick.movieId, source: DetailSource.watchlist),
          extra: {
            'title': pick.movie?.title,
            'poster': pick.movie?.posterPath
          });
    } else if (pick is WatchlistShowEntry) {
      context.push(showDetailPath(pick.showId, source: DetailSource.watchlist),
          extra: {'title': pick.title, 'poster': pick.posterPath});
    }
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

  Widget _buildWatchlistRow(WatchlistMovie item) {
    final isWatched = _watchlist.isMovieWatched(item.movieId);
    final pending =
        !_watchlist.completedEnrichment.contains('movie:${item.movieId}');
    final isLoadingProviders =
        pending && !_watchlist.movieWatchProviders.containsKey(item.movieId);
    final providers =
        _watchlist.movieWatchProviders[item.movieId] ?? const <WatchProvider>[];
    final canWatchNow = _watchlist.isAvailableOnUserProviders(item.movieId);
    return WatchlistMovieRow(
      compact: true,
      cinema: _opportunities.items[item.movieId]?.cinemaDate != null,
      watchlistItem: item,
      isWatched: isWatched,
      availableProviders: providers,
      userWatchProviderIds: _watchlist.filters.servicesOnly
          ? (_watchlist.filters.providerIds ?? _watchlist.userWatchProviderIds)
          : _watchlist.userWatchProviderIds,
      userWatchProviderMatchKeys: _watchlist.filters.servicesOnly
          ? [
              ..._watchlist.savedProviders,
              ..._watchlist.searchProviders,
              ..._watchlist.filters.serviceCatalog
            ]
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

  Widget _buildShowWatchlistRow(WatchlistShowEntry item) {
    void details() => context.push(
        showDetailPath(item.showId, source: DetailSource.watchlist),
        extra: {'title': item.title, 'poster': item.posterPath});
    return WatchlistMovieRow(
      compact: true,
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
              voteAverage: item.voteAverage,
              releaseDate: item.firstAirDate)),
      metadataOverride: [
        if (item.firstAirDate?.isNotEmpty == true)
          item.firstAirDate!.split('-').first,
        'TV show',
        if (item.runtime != null && item.runtime! > 0)
          '${item.runtime} min / ep',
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
          ? [
              ..._watchlist.savedProviders,
              ..._watchlist.searchProviders,
              ..._watchlist.filters.serviceCatalog
            ]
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
