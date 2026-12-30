import 'package:flixie_app/models/friend_recommendation.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

import '../domain/release_status.dart';
import '../domain/tonight_filters.dart';
import '../models/watchlist_filters.dart';
import '../models/watchlist_show_entry.dart';

/// Pure projection of the library and current filter choices. No I/O or listeners.
class WatchlistSelection {
  WatchlistSelection({
    required this.filters,
    required this.searchQuery,
    required this.movies,
    required this.shows,
    required this.user,
    required this.savedWatchedMovieIds,
    required this.movieFriends,
    required this.showFriends,
    required this.movieProviders,
    required this.showProviders,
    required this.experienceFits,
    required this.usesExperience,
    required this.fitsExperience,
    required this.matchesServices,
    required this.canWatchMovie,
    required this.isUserProvider,
  }) {
    _filter();
  }

  final WatchlistFilters filters;
  final String searchQuery;
  final List<WatchlistMovie> movies;
  final List<WatchlistShowEntry> shows;
  final User? user;
  final Set<int>? savedWatchedMovieIds;
  final Map<int, List<FriendRecommendationItem>> movieFriends, showFriends;
  final Map<int, List<WatchProvider>> movieProviders, showProviders;
  final Map<String, ExperienceFit> experienceFits;
  final bool usesExperience;
  final bool Function(String) fitsExperience;
  final bool Function(List<WatchProvider>) matchesServices;
  final bool Function(int) canWatchMovie;
  final bool Function(WatchProvider) isUserProvider;
  List<WatchlistMovie> _filteredWatchlist = [];
  List<WatchlistShowEntry> _filteredShowWatchlist = [];

  bool get comingSoonOnly =>
      filters.release == ReleaseStatus.comingSoon || filters.tab == 2;
  String _key(Object item) => item is WatchlistMovie
      ? 'movie:${item.movieId}'
      : 'show:${(item as WatchlistShowEntry).showId}';

  // Keep titles that pass local checks even while their remote data is missing.
  final _candidates = <Object>[];
  Iterable<Object> get enrichmentCandidates => _candidates;
  bool get _needsLookups =>
      filters.tab == 1 || filters.servicesOnly || filters.friendsOnly;
  // Paged Watchlist data already carries movie IDs and per-show watched flags.
  late final _watchedMovieIds = savedWatchedMovieIds ??
      user?.watchedMovies?.map((w) => w.movieId).toSet() ??
      <int>{};
  bool isMovieWatched(int id) => _watchedMovieIds.contains(id);
  late final _watchedShowIds = (user?.watchedShows ?? const [])
      .whereType<Map>()
      .where((w) => w['removed'] != true)
      .map((w) => watchlistInt(w['showId']))
      .toSet();

  void _filter() {
    final query = searchQuery.toLowerCase();

    _filteredWatchlist = movies.where((item) {
      if (filters.media == 2) return false;
      if (filters.recommendations?.titles.contains((false, item.movieId)) ==
          false) {
        return false;
      }
      if (filters.tab == 3 && !isMovieWatched(item.movieId)) {
        return false;
      }
      if (filters.opportunityMovieIds != null &&
          !filters.opportunityMovieIds!.contains(item.movieId)) {
        return false;
      }
      if (filters.availableMovieIds != null &&
          !filters.availableMovieIds!.contains(item.movieId)) {
        return false;
      }
      final m = item.movie;
      if (m == null) return false;
      if (filters.tab == 2 &&
          releaseStatus(m.releaseDate) != ReleaseStatus.comingSoon) {
        return false;
      }
      if (filters.release != null &&
          releaseStatus(m.releaseDate) != filters.release) {
        return false;
      }
      // Text search
      if (query.isNotEmpty && !m.title.toLowerCase().contains(query)) {
        return false;
      }
      // Genre filter
      if (!_matchesGenre(m.genres)) {
        return false;
      }
      // Min rating filter
      if (filters.minRating != null &&
          (m.voteAverage ?? 0) < filters.minRating!) {
        return false;
      }
      // Year filter
      if (filters.year != null) {
        final year = int.tryParse(m.releaseDate?.split('-').first ?? '');
        if (year != filters.year) return false;
      }
      // Max runtime filter
      if (!fitsWatchTime(m.runtime, filters.maxRuntime)) {
        return false;
      }
      if (_needsLookups) _candidates.add(item);
      if (!fitsExperience('movie:${item.movieId}') ||
          !matchesServices(movieProviders[item.movieId] ?? [])) {
        return false;
      }
      if (filters.friendsOnly &&
          !(movieFriends[item.movieId]?.any((f) => f.watched) ?? false)) {
        return false;
      }
      return filters.tab != 1 || canWatchMovie(item.movieId);
    }).toList();
    _filteredShowWatchlist = shows.where((item) {
      if (filters.media == 1) return false;
      if (filters.recommendations?.titles.contains((true, item.showId)) ==
          false) {
        return false;
      }
      if (filters.tab == 3 &&
          !item.watched &&
          (savedWatchedMovieIds != null ||
              !_watchedShowIds.contains(item.showId))) {
        return false;
      }
      if (filters.tab == 2 &&
          releaseStatus(item.firstAirDate) != ReleaseStatus.comingSoon) {
        return false;
      }
      if (filters.opportunityMovieIds != null) return false;
      if (filters.availableMovieIds != null) return false;
      if (query.isNotEmpty && !item.title.toLowerCase().contains(query)) {
        return false;
      }
      if (filters.release != null &&
          releaseStatus(item.firstAirDate) != filters.release) {
        return false;
      }
      if (!_matchesGenre(item.genres)) {
        return false;
      }
      if (filters.year != null &&
          int.tryParse(item.firstAirDate?.split('-').first ?? '') !=
              filters.year) {
        return false;
      }
      if (filters.minRating != null &&
          (item.voteAverage == null ||
              item.voteAverage! < filters.minRating!)) {
        return false;
      }
      if (!fitsWatchTime(item.runtime, filters.maxRuntime)) {
        return false;
      }
      if (_needsLookups) _candidates.add(item);
      if (!fitsExperience('show:${item.showId}') ||
          !matchesServices(showProviders[item.showId] ?? [])) {
        return false;
      }
      if (filters.friendsOnly &&
          !(showFriends[item.showId]?.any((f) => f.watched) ?? false)) {
        return false;
      }
      return filters.tab != 1 ||
          (showProviders[item.showId] ?? const []).any((provider) =>
              provider.isIncludedOffer && isUserProvider(provider));
    }).toList()
      ..sort(_compareWatchlistItems);

    // Apply sorting
    switch (filters.sort) {
      case 'runtimeAsc':
      case 'recent':
        _filteredWatchlist.sort(_compareWatchlistItems);
        break;
      case 'titleAsc':
        _filteredWatchlist.sort(
            (a, b) => (a.movie?.title ?? '').compareTo(b.movie?.title ?? ''));
        break;
      case 'titleDesc':
        _filteredWatchlist.sort(
            (a, b) => (b.movie?.title ?? '').compareTo(a.movie?.title ?? ''));
        break;
      case 'ratingDesc':
        _filteredWatchlist.sort((a, b) =>
            (b.movie?.voteAverage ?? 0).compareTo(a.movie?.voteAverage ?? 0));
        break;
      case 'yearDesc':
        _filteredWatchlist.sort((a, b) {
          final yA =
              int.tryParse(a.movie?.releaseDate?.split('-').first ?? '') ?? 0;
          final yB =
              int.tryParse(b.movie?.releaseDate?.split('-').first ?? '') ?? 0;
          return yB.compareTo(yA);
        });
        break;
      case 'yearAsc':
        _filteredWatchlist.sort((a, b) {
          final yA =
              int.tryParse(a.movie?.releaseDate?.split('-').first ?? '') ?? 0;
          final yB =
              int.tryParse(b.movie?.releaseDate?.split('-').first ?? '') ?? 0;
          return yA.compareTo(yB);
        });
        break;
    }
  }

  bool _matchesGenre(List<String> genres) =>
      filters.genre == null ||
      (filters.genre == 'Rom com'
          ? genres.contains('Comedy') && genres.contains('Romance')
          : genres.contains(filters.genre));

  List<String> allGenres() {
    final genres = <String>{'Rom com'};
    for (final item in movies) {
      genres.addAll(item.movie?.genres ?? []);
    }
    for (final show in shows) {
      genres.addAll(show.genres);
    }
    return genres.toList()..sort();
  }

  List<int> allYears() {
    final years = <int>{};
    for (final item in movies) {
      final y = int.tryParse(item.movie?.releaseDate?.split('-').first ?? '');
      if (y != null) years.add(y);
    }
    for (final show in shows) {
      final year = int.tryParse(show.firstAirDate?.split('-').first ?? '');
      if (year != null) years.add(year);
    }
    return years.toList()..sort((a, b) => b.compareTo(a));
  }

  int _compareWatchlistItems(Object first, Object second) {
    if (filters.sort == 'runtimeAsc') {
      int value(Object item) =>
          (item is WatchlistMovie
              ? item.movie?.runtime
              : (item as WatchlistShowEntry).runtime) ??
          999999;
      final comparison = value(first).compareTo(value(second));
      if (comparison != 0) return comparison;
    }
    final firstTitle = first is WatchlistMovie
        ? first.movie?.title ?? ''
        : (first as WatchlistShowEntry).title;
    final secondTitle = second is WatchlistMovie
        ? second.movie?.title ?? ''
        : (second as WatchlistShowEntry).title;
    if (filters.sort == 'titleAsc') return firstTitle.compareTo(secondTitle);
    if (filters.sort == 'titleDesc') return secondTitle.compareTo(firstTitle);

    if (filters.sort == 'ratingDesc' ||
        filters.sort == 'yearAsc' ||
        filters.sort == 'yearDesc') {
      double? value(Object item) {
        if (filters.sort == 'ratingDesc') {
          return item is WatchlistMovie
              ? item.movie?.voteAverage
              : (item as WatchlistShowEntry).voteAverage;
        }
        final date = item is WatchlistMovie
            ? item.movie?.releaseDate
            : (item as WatchlistShowEntry).firstAirDate;
        return double.tryParse(date?.split('-').first ?? '');
      }

      final a = value(first), b = value(second);
      if (a == null && b != null) return 1;
      if (b == null && a != null) return -1;
      if (a != null && b != null && a != b) {
        return filters.sort == 'yearAsc' ? a.compareTo(b) : b.compareTo(a);
      }
    }
    return _addedAt(second).compareTo(_addedAt(first));
  }

  // The same title participates in multiple comparisons during a sort.
  final _dates = Map<Object, DateTime>.identity();
  DateTime _addedAt(Object item) {
    return _dates.putIfAbsent(item, () {
      final date = item is WatchlistMovie
          ? item.createdAt
          : (item as WatchlistShowEntry).createdAt;
      return DateTime.tryParse(date ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
    });
  }

  int get visibleCount =>
      _filteredWatchlist.length + _filteredShowWatchlist.length;

  late final List<Object> visibleItems = List.unmodifiable(_buildItems());

  List<Object> _buildItems() {
    final items = <Object>[..._filteredWatchlist, ..._filteredShowWatchlist];
    if (filters.media == 0) items.sort(_compareWatchlistItems);
    if (usesExperience) {
      items.sort((a, b) =>
          experienceFits[_key(a)]!.compareTo(experienceFits[_key(b)]!));
    }
    if (comingSoonOnly) {
      DateTime releaseDate(Object item) =>
          DateTime.parse((item is WatchlistMovie
                  ? item.movie!.releaseDate!
                  : (item as WatchlistShowEntry).firstAirDate!)
              .substring(0, 10));
      items.sort((a, b) {
        final byDate = releaseDate(a).compareTo(releaseDate(b));
        return byDate != 0 ? byDate : _compareWatchlistItems(a, b);
      });
    }
    return items;
  }
}

/// Only a confirmed release qualifies. Do not treat a missing or malformed
/// date as evidence that a title can be watched tonight.
bool canPickTonight(Object item, {DateTime? now}) {
  final date = item is WatchlistMovie
      ? item.movie?.releaseDate
      : (item as WatchlistShowEntry).firstAirDate;
  return releaseStatus(date, now: now) == ReleaseStatus.outNow;
}
