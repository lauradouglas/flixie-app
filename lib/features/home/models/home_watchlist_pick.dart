import 'package:flixie_app/features/movies/models/regional_title_info.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

/// Public country-specific evidence; null means the lookup did not succeed.
class HomeWatchlistEvidence {
  const HomeWatchlistEvidence({this.offers, this.releases});
  final List<WatchProvider>? offers;
  final List<RegionalRelease>? releases;
}

enum HomeWatchlistKind { cinema, included, free }

class HomeWatchlistPick {
  const HomeWatchlistPick(this.movie, this.kind,
      {this.provider, this.recentRelease});
  final WatchlistMovieDetails movie;
  final HomeWatchlistKind kind;
  final String? provider;
  final DateTime? recentRelease;
  String get availabilityTitle => switch (kind) {
        HomeWatchlistKind.cinema => 'Cinema release',
        HomeWatchlistKind.included => provider?.trim().isNotEmpty == true
            ? 'On ${provider!.trim()}'
            : 'On your services',
        HomeWatchlistKind.free => 'Free to watch',
      };
  String? get availabilityDetail =>
      kind == HomeWatchlistKind.cinema ? 'Check showtimes' : null;
  String get label => switch (kind) {
        HomeWatchlistKind.cinema => 'Cinema release\nCheck showtimes',
        HomeWatchlistKind.included => 'On $provider',
        HomeWatchlistKind.free => 'Free to watch',
      };
}
