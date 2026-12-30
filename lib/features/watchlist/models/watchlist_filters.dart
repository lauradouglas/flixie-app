import 'watchlist_opportunity.dart';
import 'package:flixie_app/models/watch_provider.dart';
import '../domain/release_status.dart';
import '../domain/tonight_filters.dart';

/// A snapshot of accepted titles from current Close Friends. A null sender
/// includes every Close Friend. Movie and TV identifiers can overlap.
class RecommendationFilter {
  RecommendationFilter(this.senderId, Set<(bool, int)> titles)
      : titles = Set.unmodifiable(titles);
  final String? senderId;
  final Set<(bool, int)> titles;
}

/// Editable filter choices; apply changes through WatchlistController.updateFilters.
class WatchlistFilters {
  WatchlistFilters();

  WatchlistFilters.copy(WatchlistFilters source) {
    media = source.media;
    sort = source.sort;
    tab = source.tab;
    mood = source.mood;
    avoid = Set.of(source.avoid);
    request = source.request;
    findingToday = source.findingToday;
    servicesOnly = source.servicesOnly;
    includeRentals = source.includeRentals;
    providerIds =
        source.providerIds == null ? null : Set.of(source.providerIds!);
    genre = source.genre;
    minRating = source.minRating;
    year = source.year;
    maxRuntime = source.maxRuntime;
    release = source.release;
    friendsOnly = source.friendsOnly;
    recommendations = source.recommendations;
    availableMovieIds = source.availableMovieIds == null
        ? null
        : Set.of(source.availableMovieIds!);
    opportunity = source.opportunity;
    serviceCatalog = source.serviceCatalog;
    opportunityMovieIds = source.opportunityMovieIds == null
        ? null
        : Set.of(source.opportunityMovieIds!);
  }

  /// Keep the live media selection and notification scope when applying a draft.
  void applySortAndFilter(WatchlistFilters draft) {
    release = draft.release;
    tab = draft.tab;
    servicesOnly = draft.servicesOnly;
    includeRentals = draft.includeRentals;
    providerIds = draft.providerIds?.toSet();
    serviceCatalog = draft.serviceCatalog;
    friendsOnly = draft.friendsOnly;
    recommendations = draft.recommendations;
    opportunity = draft.opportunity;
    genre = draft.genre;
    minRating = draft.minRating;
    year = draft.year;
    maxRuntime = draft.maxRuntime;
    sort = draft.sort;
  }

  WatchlistOpportunityKind? opportunity;
  List<WatchProvider> serviceCatalog = const [];

  int get activeCount => [
        opportunity != null,
        servicesOnly,
        tab != 0,
        release != null,
        friendsOnly,
        recommendations != null,
        maxRuntime != null,
        genre != null,
        sort != 'recent',
        minRating != null,
        year != null,
      ].where((active) => active).length;

  int media = 0;
  String sort = 'recent';
  int tab = 0;
  WatchlistMood mood = WatchlistMood.any;
  Set<String> avoid = {};
  String request = '';
  bool findingToday = false;
  bool servicesOnly = false;
  bool includeRentals = false;
  Set<int>? providerIds;
  String? genre;
  double? minRating;
  int? year;
  int? maxRuntime;
  ReleaseStatus? release;
  bool friendsOnly = false;
  RecommendationFilter? recommendations;
  Set<int>? availableMovieIds;
  Set<int>? opportunityMovieIds;
}
