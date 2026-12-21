import '../watch_log_feedback.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import '../rewatch_reflection_flow.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import '../widgets/watched_shows_history.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_entry_review_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/external_watch_invite_sheet.dart';
import 'package:flixie_app/features/movies/models/external_watch_invite.dart';
import 'package:uuid/uuid.dart';
import 'package:flixie_app/features/movies/models/watch_log_details.dart';
import 'package:flixie_app/features/social/data/friend_service.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/core/widgets/load_failure_notice.dart';
import '../widgets/watch_history_card.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flixie_app/models/watched_movie.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/review.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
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

  List<_WatchedEntry> _all = [];
  List<_WatchedEntry> _filtered = [];
  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  int _loadGeneration = 0;
  // Sort options: dateDesc, dateAsc, titleAsc, titleDesc
  String _sortBy = 'dateDesc';
  bool _showShows = false;
  int? _showCount;
  int _activityVersion = -1;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_applyFilter);
  }

  String? _viewer;
  bool _initialized = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider>();
    final viewer = auth.dbUser?.id;
    if (!_initialized || viewer != _viewer) {
      final changedAccount = _initialized;
      _initialized = true;
      _viewer = viewer;
      _loadGeneration++;
      _activityVersion = -1;
      _showCount = null;
      _all = [];
      _filtered = [];
      _loading = true;
      _error = null;
      if (changedAccount) {
        _showShows = false;
        _sortBy = 'dateDesc';
        _searchController.clear();
      }
    }
    if (widget.active && _activityVersion != auth.activityVersion) _load();
  }

  @override
  void didUpdateWidget(covariant WatchHistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active &&
        !oldWidget.active &&
        _activityVersion != context.read<AuthProvider>().activityVersion) {
      _load();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    _activityVersion = context.read<AuthProvider>().activityVersion;
    final userId = context.read<AuthProvider>().dbUser?.id;
    bool isCurrent() =>
        mounted &&
        generation == _loadGeneration &&
        context.read<AuthProvider>().dbUser?.id == userId;
    if (userId == null) {
      setState(() {
        _loading = false;
        _error = 'Sign in to load your watch history.';
      });
      return;
    }
    setState(() {
      _loading = _all.isEmpty;
      _refreshing = true;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        UserService.getUserWatchedMovies(userId),
        UserService.getUserMovieReviews(userId),
      ]);
      if (!isCurrent()) return;
      final watched = results[0] as List<WatchedMovie>;
      final reviews = results[1] as List<Review>;
      final reviewsByMovie = <int, Review>{
        for (final review in reviews)
          if (review.movieId != null) review.movieId!: review
      };
      final history = <int, List<MovieWatchEntry>>{};
      void publish() {
        if (!isCurrent()) return;
        _all = watched
            .map((item) => _toWatchedEntry(item,
                watches: history[item.movieId] ?? const [],
                review: reviewsByMovie[item.movieId]))
            .where((entry) => entry.movie != null)
            .toList();
        _loading = false;
        _applyFilter();
      }

      // Show the useful base library immediately; enrich details in bounded batches.
      publish();
      var detailFailed = false;
      for (var offset = 0; offset < watched.length; offset += 4) {
        if (!isCurrent()) return;
        await Future.wait(watched.skip(offset).take(4).map((item) async {
          try {
            history[item.movieId] = await WatchlistActionsController.instance
                .getMovieWatchHistory(userId, item.movieId);
          } catch (_) {
            detailFailed = true;
          }
        }));
        publish();
      }
      if (isCurrent() && detailFailed) {
        setState(() => _error =
            'Some watch details couldn’t load. Your saved history is still here.');
      }
    } catch (_) {
      if (isCurrent()) {
        setState(() => _error = 'Couldn’t load your watch history.');
      }
    } finally {
      if (isCurrent()) {
        setState(() {
          _loading = false;
          _refreshing = false;
        });
      }
    }
  }

  _WatchedEntry _toWatchedEntry(
    WatchedMovie item, {
    required List<MovieWatchEntry> watches,
    Review? review,
  }) {
    WatchlistMovieDetails? movie;
    final rawMovie = item.movie;
    if (rawMovie != null) {
      try {
        movie = WatchlistMovieDetails.fromJson(rawMovie);
      } catch (_) {}
    }
    final sortedWatches = [...watches]..sort(
        (a, b) => _parseDate(b.watchedAt).compareTo(_parseDate(a.watchedAt)));
    final latestWatch = sortedWatches.isEmpty ? null : sortedWatches.first;
    return _WatchedEntry(
      id: item.id,
      movieId: item.movieId,
      watchedAt: latestWatch != null ? latestWatch.watchedAt : item.watchedAt,
      rating: latestWatch?.rating ?? item.rating,
      notes: latestWatch?.notes ?? item.notes,
      movie: movie,
      watches: sortedWatches,
      review: review,
    );
  }

  Future<void> _openWatchEntry(_WatchedEntry entry,
      {MovieWatchEntry? initial}) async {
    final userId = context.read<AuthProvider>().dbUser?.id;
    if (userId == null) return;
    final draftId = const Uuid().v4();
    var details = const WatchLogDetails();
    ExternalWatchInvite? invite = initial?.externalInvite;
    var writeReview = false;
    MovieWatchEntry? reviewWatch;
    await showMovieWatchLogSheet<void>(
      movieId: entry.movieId,
      movieTitle: entry.movie?.title,
      releaseDate: entry.movie?.releaseDate,
      editingExisting: initial != null,
      context: context,
      builder: (_) => RewatchLogSheet(
        movieTitle: entry.movie?.title,
        showReviewOption: true,
        onReviewSelected: (value) => writeReview = value,
        loadFriends: (initial?.externalInvite == null)
            ? () async => (await FriendService.getFriends(userId)).friendships
            : null,
        onDetailsChanged: (value) => details = value,
        initial: initial,
        isRewatch: initial == null && entry.watches.isNotEmpty,
        previousWatch: initial == null ? entry.watches.firstOrNull : null,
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
                movieId: entry.movieId,
                watchedAt: watchedAt,
                rating: rating,
                recommended: recommended,
                notes: notes,
              ),
            );
            reviewWatch = savedWatch;
            if (mounted && context.read<AuthProvider>().dbUser?.id == userId) {
              context.read<WatchSoonController?>()?.watchLogged(entry.movieId);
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
                movieId: entry.movieId,
                watchedAt: watchedAt,
                rating: rating,
                recommended: recommended,
                notes: notes,
              ),
            );
            reviewWatch = updatedWatch;
            invite = updatedWatch.externalInvite;
          }
          if (mounted) context.read<AuthProvider>().markActivityChanged();
        },
      ),
    );
    if (mounted && writeReview && reviewWatch != null) {
      await showWatchEntryReviewSheet(context,
          userId: userId,
          movieId: entry.movieId,
          mediaTitle: entry.movie?.title,
          mediaPoster: entry.movie?.posterPath,
          watchedAt: reviewWatch!.watchedAt,
          watchEntryId: reviewWatch!.id,
          rating: reviewWatch!.rating,
          recommended: reviewWatch!.recommended,
          initialTitle: initial?.reviewTitle,
          initialBody: initial?.reviewBody,
          initialContainsSpoilers: initial?.reviewContainsSpoilers ?? false);
    }
    if (initial == null && reviewWatch != null && mounted) {
      await offerRewatchReflection(context,
          userId: userId, saved: reviewWatch!, movieTitle: entry.movie?.title);
    }
    if (mounted &&
        context.read<AuthProvider>().dbUser?.id == userId &&
        invite?.available == true) {
      await showExternalWatchInviteSheet(
          context, invite!, entry.movie?.title ?? 'this film');
    }
    if (initial == null &&
        reviewWatch != null &&
        mounted &&
        context.read<AuthProvider>().dbUser?.id == userId) {
      await showWatchLogFeedback(context,
          entry: reviewWatch!,
          title: entry.movie?.title,
          posterPath: entry.movie?.posterPath,
          isCurrent: () => context.read<AuthProvider>().dbUser?.id == userId,
          allowGuidance: !writeReview &&
              invite?.available != true &&
              entry.watches.isEmpty);
    }
    if (mounted) await _load();
  }

  Future<void> _writeReview(_WatchedEntry entry) async {
    final auth = context.read<AuthProvider>();
    final userId = auth.dbUser?.id;
    if (userId == null) return;
    await showModalBottomSheet<Review>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WriteReviewSheet(
        movieId: entry.movieId,
        mediaTitle: entry.movie?.title,
        mediaPoster: entry.movie?.posterPath,
        initialRating: entry.rating,
        userId: userId,
        onSubmitted: (_) {
          auth.invalidateCachedReviews();
          auth.markActivityChanged();
        },
      ),
    );
    if (mounted) await _load();
  }

  void _applyFilter() {
    final q = _searchController.text.toLowerCase();
    var list = _all.where((e) {
      if (q.isEmpty) return true;
      return (e.movie?.title.toLowerCase().contains(q)) ?? false;
    }).toList();

    switch (_sortBy) {
      case 'dateDesc':
        list.sort((a, b) =>
            _parseDate(b.watchedAt).compareTo(_parseDate(a.watchedAt)));
        break;
      case 'dateAsc':
        list.sort((a, b) =>
            _parseDate(a.watchedAt).compareTo(_parseDate(b.watchedAt)));
        break;
      case 'titleAsc':
        list.sort(
            (a, b) => (a.movie?.title ?? '').compareTo(b.movie?.title ?? ''));
        break;
      case 'titleDesc':
        list.sort(
            (a, b) => (b.movie?.title ?? '').compareTo(a.movie?.title ?? ''));
        break;
    }
    setState(() => _filtered = list);
  }

  DateTime _parseDate(String? iso) =>
      DateTime.tryParse(iso ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);

  String _formatDate(String? iso) {
    final dt = DateTime.tryParse(iso ?? '');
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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(
                key: const ValueKey('watch-history-search'),
                controller: _searchController,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: _showShows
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
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FlixiePill.choice(
                        label: const Text('Films'),
                        selected: !_showShows,
                        onSelected: (_) => setState(() => _showShows = false)),
                    FlixiePill.choice(
                        label: const Text('Shows'),
                        selected: _showShows,
                        onSelected: (_) => setState(() => _showShows = true)),
                    TextButton(
                      key: const ValueKey('watch-history-sort'),
                      onPressed: _chooseSort,
                      child: Text(_sortLabels[_sortBy]!),
                    ),
                    IconButton(
                        tooltip: 'Refresh watch history',
                        onPressed: _refreshing ? null : _load,
                        icon: const Icon(Icons.refresh_rounded)),
                  ]),
              if (_showShows && _showCount != null)
                Text('$_showCount shows watched',
                    style: Theme.of(context).textTheme.bodyMedium),
              if (!_showShows &&
                  !_loading &&
                  (_error == null || _all.isNotEmpty))
                Text('${_all.length} films watched',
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

  Widget _buildResults() => _showShows
      ? WatchedShowsHistory(
          compact: widget.embedded,
          active: widget.active,
          query: _searchController.text,
          sortBy: _sortBy,
          onCountChanged: (count) {
            if (mounted && count != _showCount) {
              setState(() => _showCount = count);
            }
          })
      : _loading
          ? const ContentListSkeleton()
          : _error != null && _all.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                      child: LoadFailureNotice(
                          message: _error!,
                          onRetry: _load,
                          retrying: _refreshing)))
              : Column(children: [
                  if (_error != null)
                    LoadFailureNotice(
                        message: _error!,
                        onRetry: _load,
                        retrying: _refreshing),
                  Expanded(child: _buildHistory()),
                ]);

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
            if (_showShows && _showCount != null)
              Text('$_showCount shows watched',
                  style: TextStyle(color: context.colors.medium, fontSize: 12)),
            if (!_showShows && !_loading && (_error == null || _all.isNotEmpty))
              Text('${_all.length} films watched',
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
                  onSelected: (_) => setState(() => _showShows = false)),
              FlixiePill.choice(
                  label: const Text('Shows'),
                  selected: _showShows,
                  onSelected: (_) => setState(() => _showShows = true)),
            ])),
        Expanded(
            child: _showShows
                ? WatchedShowsHistory(
                    query: _searchController.text,
                    sortBy: _sortBy,
                    onCountChanged: (count) {
                      if (mounted && count != _showCount) {
                        setState(() => _showCount = count);
                      }
                    })
                : _loading
                    ? const ContentListSkeleton()
                    : _error != null && _all.isEmpty
                        ? Center(
                            child: SingleChildScrollView(
                                child: LoadFailureNotice(
                                    message: _error!,
                                    onRetry: _load,
                                    retrying: _refreshing)))
                        : Column(children: [
                            if (_error != null)
                              LoadFailureNotice(
                                  message: _error!,
                                  onRetry: _load,
                                  retrying: _refreshing),
                            Expanded(child: _buildHistory()),
                          ])),
      ]),
    );
  }

  Widget _buildHistory() {
    if (_filtered.isEmpty) return _buildEmpty();
    Widget buildEntry(BuildContext context, int i) {
      final entry = _filtered[i];
      return WatchHistoryCard(
        compact: widget.embedded,
        title: entry.movie!.title,
        posterPath: entry.movie!.posterPath,
        rating: entry.rating,
        reviewed: entry.review != null,
        watchCount: entry.watches.isEmpty ? null : entry.watches.length,
        formattedDate: _formatDate(entry.watchedAt),
        onTap: () => context.push(movieDetailPath(
          entry.movieId,
          source: DetailSource.watchHistory,
        )),
        onLogAgain: () => _openWatchEntry(entry),
        onCompare: () {
          final userId = context.read<AuthProvider>().dbUser?.id;
          if (userId != null) {
            showRewatchHistory(context,
                userId: userId,
                movieId: entry.movieId,
                movieTitle: entry.movie!.title);
          }
        },
        onEditEntry: entry.watches.isEmpty
            ? null
            : () => _openWatchEntry(
                  entry,
                  initial: entry.watches.first,
                ),
        onWriteReview: entry.review == null ? () => _writeReview(entry) : null,
      );
    }

    if (widget.embedded) {
      return ListView.separated(
        key: const PageStorageKey('watched-films-list'),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        itemCount: _filtered.length,
        separatorBuilder: (context, _) =>
            Divider(color: context.colors.tabBarBorder, height: 25),
        itemBuilder: buildEntry,
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.48,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12),
      itemCount: _filtered.length,
      itemBuilder: buildEntry,
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: SingleChildScrollView(
          child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.history, size: 64, color: context.colors.medium),
          const SizedBox(height: 16),
          Text(
            _searchController.text.isNotEmpty
                ? 'No films found'
                : 'No watch history yet',
            style: TextStyle(color: context.colors.medium, fontSize: 14),
          ),
        ],
      )),
    );
  }
}

// ---------------------------------------------------------------------------
// Internal data class
// ---------------------------------------------------------------------------

class _WatchedEntry {
  final String id;
  final int movieId;
  final String? watchedAt;
  final double? rating;
  final String? notes;
  final WatchlistMovieDetails? movie;
  final List<MovieWatchEntry> watches;
  final Review? review;

  const _WatchedEntry({
    required this.id,
    required this.movieId,
    this.watchedAt,
    this.rating,
    this.notes,
    this.movie,
    this.watches = const [],
    this.review,
  });
}

// ---------------------------------------------------------------------------
// Card widget
// ---------------------------------------------------------------------------
