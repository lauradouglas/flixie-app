import '../watch_log_feedback.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watchlist_library_switch.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import '../rewatch_reflection_flow.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import '../controllers/watch_history_controller.dart';
import '../../models/watch_history_item.dart';
import '../widgets/watch_history_results.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_entry_review_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/external_watch_invite_sheet.dart';
import 'package:flixie_app/features/movies/models/external_watch_invite.dart';
import 'package:uuid/uuid.dart';
import 'package:flixie_app/features/movies/models/watch_log_details.dart';
import 'package:flixie_app/features/social/data/friend_service.dart';
import '../widgets/watch_history_card.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/review.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watchlist_actions_controller.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_log_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/write_review_sheet.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';

const List<String> _kMonths = [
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
  'Dec',
];

class WatchHistoryScreen extends StatefulWidget {
  const WatchHistoryScreen(
      {super.key, this.embedded = false, this.active = true});
  final bool embedded;
  final bool active;

  @override
  State<WatchHistoryScreen> createState() => _WatchHistoryScreenState();
}

class _WatchHistoryScreenState extends State<WatchHistoryScreen> {
  final _searchController = TextEditingController();

  late WatchHistoryController _films, _shows;
  WatchHistoryController get _history => _showShows ? _shows : _films;
  String _sortBy = 'dateDesc';
  bool _showShows = false;
  bool _initialized = false;
  String? _viewer;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_applyFilter);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider>();
    final viewer = auth.dbUser?.id;
    if (!_initialized || viewer != _viewer) {
      if (_initialized) {
        _films.dispose();
        _shows.dispose();
        _showShows = false;
        _sortBy = 'dateDesc';
        _searchController.removeListener(_applyFilter);
        _searchController.clear();
        _searchController.addListener(_applyFilter);
      }
      _initialized = true;
      _viewer = viewer;
      _films = WatchHistoryController(viewer)..addListener(_changed);
      _shows = WatchHistoryController(viewer, shows: true)
        ..addListener(_changed);
    }
    _activate();
  }

  void _activate() {
    if (!widget.active) return;
    _history.activate(context.read<AuthProvider>().activityVersion,
        _searchController.text, _sortBy);
  }

  void _applyFilter() {
    _activate();
    _changed();
  }

  void _selectShows(bool shows) {
    setState(() => _showShows = shows);
    _activate();
  }

  @override
  void didUpdateWidget(covariant WatchHistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _activate();
  }

  @override
  void dispose() {
    _films.dispose();
    _shows.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _savedActivity(AuthProvider auth) {
    _films.savedActivity(auth.activityVersion);
    _shows.savedActivity(auth.activityVersion);
  }

  void _notice(String text) {
    ScaffoldMessenger.of(context).showFlixieToast(
        FlixieToast(type: FlixieToastType.error, content: Text(text)));
  }

  Future<void> _openWatchEntry(WatchHistoryItem entry,
      {bool edit = false}) async {
    final auth = context.read<AuthProvider>();
    final userId = auth.dbUser?.id;
    if (userId == null || _opening) return;
    final films = _films;
    bool current() => mounted && _films == films && auth.dbUser?.id == userId;
    var latest = entry.latest;
    if (latest == null && (edit || entry.watchCount != null)) {
      // Paged cards carry counts only. Resolve the selected diary entry on
      // demand so editing keeps its notes, plan, companions and review.
      _opening = true;
      try {
        latest =
            (await films.service.filmWatches(userId, entry.id)).firstOrNull;
        if (latest == null) throw StateError('Missing watch entry');
      } catch (_) {
        if (current()) _notice('Couldn’t load this watch. Please try again.');
        return;
      } finally {
        _opening = false;
      }
      if (!mounted || !current() || ModalRoute.isCurrentOf(context) == false) {
        return;
      }
    }
    final initial = edit ? latest : null;
    final draftId = const Uuid().v4();
    var details = const WatchLogDetails();
    ExternalWatchInvite? invite = initial?.externalInvite;
    var writeReview = false;
    MovieWatchEntry? reviewWatch;
    await showMovieWatchLogSheet<void>(
      movieId: entry.id,
      movieTitle: entry.title,
      releaseDate: entry.releaseDate,
      editingExisting: initial != null,
      isCurrent: current,
      context: context,
      builder: (_) => RewatchLogSheet(
        movieTitle: entry.title,
        showReviewOption: true,
        onReviewSelected: (value) => writeReview = value,
        loadFriends: (initial?.externalInvite == null)
            ? () async => (await FriendService.getFriends(userId)).friendships
            : null,
        onDetailsChanged: (value) => details = value,
        initial: initial,
        isRewatch: initial == null && latest != null,
        previousWatch: initial == null ? latest : null,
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
          if (initial == null) {
            final savedWatch =
                await WatchlistActionsController.instance.logMovieWatch(
              userId,
              LogMovieWatchRequest(
                watchedAtCinema: details.watchedAtCinema,
                draftId: draftId,
                companionId: details.companion?.id,
                companionIds:
                    details.companions.map((friend) => friend.id).toList(),
                externalCompanionName: details.externalCompanionName,
                movieId: entry.id,
                watchedAt: watchedAt,
                rating: rating,
                recommended: recommended,
                notes: notes,
              ),
            );
            reviewWatch = savedWatch;
            if (mounted && context.read<AuthProvider>().dbUser?.id == userId) {
              context.read<WatchSoonController?>()?.watchLogged(entry.id);
            }
            invite = savedWatch.externalInvite;
          } else {
            final updatedWatch =
                await WatchlistActionsController.instance.updateMovieWatch(
              userId,
              initial.id,
              UpdateMovieWatchRequest(
                watchedAtCinema: details.watchedAtCinema,
                companionIds:
                    details.companions.map((friend) => friend.id).toList(),
                companionId:
                    initial.planId == null ? details.companion?.id : null,
                externalCompanionName: details.externalCompanionName,
                draftId: draftId,
                movieId: entry.id,
                watchedAt: watchedAt,
                rating: rating,
                recommended: recommended,
                notes: notes,
              ),
            );
            reviewWatch = updatedWatch;
            invite = updatedWatch.externalInvite;
          }
          if (current()) {
            auth.markActivityChanged();
            _savedActivity(auth);
          }
        },
      ),
    );
    if (!mounted || !current() || reviewWatch == null) return;
    if (writeReview) {
      await showWatchEntryReviewSheet(context,
          userId: userId,
          movieId: entry.id,
          mediaTitle: entry.title,
          mediaPoster: entry.posterPath,
          watchedAt: reviewWatch!.watchedAt,
          watchEntryId: reviewWatch!.id,
          rating: reviewWatch!.rating,
          recommended: reviewWatch!.recommended,
          initialTitle: initial?.reviewTitle,
          initialBody: initial?.reviewBody,
          initialContainsSpoilers: initial?.reviewContainsSpoilers ?? false,
          onReviewSaved: () {
        if (!current()) return;
        _savedActivity(auth);
        films.patch(entry.id, reviewed: true);
      });
    }
    if (!current()) return;
    try {
      final watches = await films.service.filmWatches(userId, entry.id);
      if (!mounted || !current()) return;
      if (watches.isEmpty) throw StateError('Missing saved watch');
      films.patch(entry.id, watches: watches);
      if (initial == null) {
        await offerRewatchReflection(context,
            userId: userId,
            saved: reviewWatch!,
            movieTitle: entry.title,
            history: watches);
      }
    } catch (_) {
      if (!current()) return;
      _notice('Watch saved. Refresh history to see the latest details.');
    }
    if (mounted &&
        context.read<AuthProvider>().dbUser?.id == userId &&
        invite?.available == true) {
      await showExternalWatchInviteSheet(context, invite!, entry.title);
    }
    if (initial == null &&
        reviewWatch != null &&
        mounted &&
        context.read<AuthProvider>().dbUser?.id == userId) {
      await showWatchLogFeedback(context,
          entry: reviewWatch!,
          title: entry.title,
          posterPath: entry.posterPath,
          isCurrent: () => context.read<AuthProvider>().dbUser?.id == userId,
          allowGuidance:
              !writeReview && invite?.available != true && latest == null);
    }
  }

  Future<void> _writeReview(WatchHistoryItem entry) async {
    final auth = context.read<AuthProvider>();
    final userId = auth.dbUser?.id;
    if (userId == null) return;
    final history = _history;
    await showModalBottomSheet<Review>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WriteReviewSheet(
        movieId: history.shows ? null : entry.id,
        showId: history.shows ? entry.id : null,
        mediaTitle: entry.title,
        mediaPoster: entry.posterPath,
        initialRating: entry.rating,
        userId: userId,
        onSubmitted: (_) {
          if (!mounted || auth.dbUser?.id != userId) return;
          auth.invalidateCachedReviews();
          auth.markActivityChanged();
          _savedActivity(auth);
          history.patch(entry.id, reviewed: true);
        },
      ),
    );
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '';
    return '${dt.day} ${_kMonths[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.embedded) return _buildStandalone(context);
    return NestedScrollView(
      key: const PageStorageKey('embedded-watch-history'),
      headerSliverBuilder: (context, innerScrolled) => [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 15, 18, 0),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(
                key: const ValueKey('watch-history-search'),
                controller: _searchController,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: context.colors.surfaceElevated,
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          BorderSide(color: context.colors.tabBarBorder)),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  hintText: MediaQuery.textScalerOf(context).scale(15) * 12 >
                          MediaQuery.sizeOf(context).width - 118
                      ? 'Search'
                      : _showShows
                          ? 'Search watched shows...'
                          : 'Search watched films...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          key: const ValueKey('watch-history-clear-search'),
                          tooltip: 'Clear history search',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchController.clear();
                            FocusScope.of(context).unfocus();
                          }),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                  spacing: 18,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    LibraryTab(
                        label: 'Films',
                        selected: !_showShows,
                        onTap: () => _selectShows(false)),
                    LibraryTab(
                        label: 'Shows',
                        selected: _showShows,
                        onTap: () => _selectShows(true)),
                    TextButton(
                      key: const ValueKey('watch-history-sort'),
                      onPressed: _chooseSort,
                      child: Text(_sortLabels[_sortBy]!),
                    ),
                    IconButton(
                        tooltip: 'Refresh watch history',
                        onPressed:
                            _history.refreshing ? null : _history.refresh,
                        icon: const Icon(Icons.refresh_rounded)),
                  ]),
              if (_showShows && !_shows.loading && _shows.error == null)
                Text('${_shows.total} shows watched',
                    style: Theme.of(context).textTheme.bodyMedium),
              if (!_showShows &&
                  !_films.loading &&
                  (_films.error == null || _films.items.isNotEmpty))
                Text('${_films.total} films watched',
                    style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 8),
            ]),
          ),
        ),
      ],
      body: _buildResults(),
    );
  }

  static const _sortLabels = {
    'dateDesc': 'Newest first',
    'dateAsc': 'Oldest first',
    'titleAsc': 'Title A–Z',
    'titleDesc': 'Title Z–A',
  };

  Future<void> _chooseSort() async {
    final viewer = context.read<AuthProvider>().dbUser?.id;
    final result = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: BoxConstraints(
          maxWidth: 560, maxHeight: MediaQuery.sizeOf(context).height * .85),
      builder: (sheetContext) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Sort watch history',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                for (final entry in _sortLabels.entries) ...[
                  if (entry.key != _sortLabels.keys.first)
                    const Divider(height: 1),
                  ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(entry.value),
                      trailing: _sortBy == entry.key
                          ? const Icon(Icons.check_rounded)
                          : null,
                      onTap: () => Navigator.of(sheetContext).pop(entry.key)),
                ],
              ]),
        ),
      ),
    );
    if (result == null ||
        !mounted ||
        context.read<AuthProvider>().dbUser?.id != viewer) {
      return;
    }
    _sortBy = result;
    _applyFilter();
  }

  Widget _buildResults() {
    final history = _history;
    return WatchHistoryResults(
        history: history,
        compact: widget.embedded,
        searching: _searchController.text.isNotEmpty,
        buildEntry: (context, index) {
          final entry = history.items[index];
          return WatchHistoryCard(
            compact: widget.embedded,
            title: entry.title,
            posterPath: entry.posterPath,
            rating: entry.rating,
            reviewed: entry.reviewed,
            watchCount: entry.watchCount,
            dateLabel: history.shows ? 'Added to watched' : 'Watched',
            formattedDate: _formatDate(entry.date),
            onTap: () => context.push(history.shows
                ? '/shows/${entry.id}'
                : movieDetailPath(entry.id, source: DetailSource.watchHistory)),
            onLogAgain: history.shows ? null : () => _openWatchEntry(entry),
            onCompare: history.shows
                ? null
                : () {
                    final userId = context.read<AuthProvider>().dbUser?.id;
                    if (userId != null) {
                      showRewatchHistory(context,
                          userId: userId,
                          movieId: entry.id,
                          movieTitle: entry.title);
                    }
                  },
            onEditEntry: entry.watchCount == null
                ? null
                : () => _openWatchEntry(entry, edit: true),
            onWriteReview: entry.reviewed ? null : () => _writeReview(entry),
          );
        });
  }

  Widget _buildStandalone(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: context.colors.background,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Watch History',
                style: TextStyle(
                    color: context.colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            if (_showShows && !_shows.loading && _shows.error == null)
              Text('${_shows.total} shows watched',
                  style: TextStyle(color: context.colors.medium, fontSize: 12)),
            if (!_showShows &&
                !_films.loading &&
                (_films.error == null || _films.items.isNotEmpty))
              Text('${_films.total} films watched',
                  style: TextStyle(color: context.colors.medium, fontSize: 12)),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: context.colors.tabBarBackgroundFocused,
              borderRadius: BorderRadius.circular(8),
            ),
            child: DropdownButton<String>(
              value: _sortBy,
              underline: const SizedBox(),
              dropdownColor: context.colors.tabBarBackgroundFocused,
              style: TextStyle(color: context.colors.white, fontSize: 13),
              icon: Icon(Icons.arrow_drop_down, color: context.colors.white),
              items: const [
                DropdownMenuItem(
                    value: 'dateDesc', child: Text('Newest First')),
                DropdownMenuItem(value: 'dateAsc', child: Text('Oldest First')),
                DropdownMenuItem(value: 'titleAsc', child: Text('Title A-Z')),
                DropdownMenuItem(value: 'titleDesc', child: Text('Title Z-A')),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() => _sortBy = v);
                _applyFilter();
              },
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _searchController,
              style: TextStyle(color: context.colors.white),
              decoration: InputDecoration(
                hintText: _showShows
                    ? 'Search watched shows...'
                    : 'Search watched films...',
                hintStyle: TextStyle(color: context.colors.medium),
                prefixIcon: Icon(Icons.search, color: context.colors.medium),
                filled: true,
                fillColor: context.colors.tabBarBackgroundFocused,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
        ),
      ),
      body: Column(children: [
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Wrap(spacing: 8, children: [
              FlixiePill.choice(
                  label: const Text('Films'),
                  selected: !_showShows,
                  onSelected: (_) => _selectShows(false)),
              FlixiePill.choice(
                  label: const Text('Shows'),
                  selected: _showShows,
                  onSelected: (_) => _selectShows(true)),
            ])),
        Expanded(child: _buildResults()),
      ]),
    );
  }
}
