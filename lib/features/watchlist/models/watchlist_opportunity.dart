enum WatchlistOpportunityKind { newOnServices, cinema, onServices }

extension WatchlistOpportunityLabel on WatchlistOpportunityKind {
  String get label => switch (this) {
        WatchlistOpportunityKind.newOnServices => 'New on your services',
        WatchlistOpportunityKind.cinema => 'New cinema releases',
        WatchlistOpportunityKind.onServices => 'On your services',
      };
}

class WatchlistOpportunity {
  const WatchlistOpportunity(
      {required this.movieId,
      this.onServices,
      this.providers = const [],
      this.recentProviders = const [],
      this.cinemaDate,
      this.cinemaChecked = false});
  final int movieId;
  final bool? onServices;
  final List<String> providers, recentProviders;
  final String? cinemaDate;
  final bool cinemaChecked;
  factory WatchlistOpportunity.fromJson(Map<String, dynamic> json) =>
      WatchlistOpportunity(
          movieId: json['movieId'] as int,
          onServices: json['onServices'] as bool?,
          providers: (json['providers'] as List).cast<String>(),
          recentProviders: (json['recentProviders'] as List).cast<String>(),
          cinemaDate: json['cinemaDate'] as String?,
          cinemaChecked: json['cinemaChecked'] as bool);
  bool matches(WatchlistOpportunityKind kind) => switch (kind) {
        WatchlistOpportunityKind.newOnServices => recentProviders.isNotEmpty,
        WatchlistOpportunityKind.cinema => cinemaDate != null,
        WatchlistOpportunityKind.onServices => onServices == true,
      };
  bool checked(WatchlistOpportunityKind kind) =>
      kind == WatchlistOpportunityKind.cinema
          ? cinemaChecked
          : onServices != null;
}
