import 'package:flixie_app/features/home/data/home_watchlist_data_service.dart';
import 'package:flixie_app/features/home/models/home_watchlist_pick.dart';
import 'package:flixie_app/features/movies/models/regional_title_info.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../../support/film_guidance_fixture.dart';

/// Illustrative dates/offers, confined to offline tests and the native preview.
class HomeWatchlistFixtureService extends HomeWatchlistDataService {
  bool offline = false;
  bool paidOnly = false;
  @override
  Future<HomeWatchlistEvidence> evidence(int id, String region) async {
    if (offline) throw StateError('Fictional offline availability');
    if (paidOnly) {
      return HomeWatchlistEvidence(offers: [
        WatchProvider.fromJson(
            {'id': 8, 'providerName': 'Netflix', 'availabilityType': 'rent'})
      ], releases: const []);
    }
    final today = DateTime.now();
    return HomeWatchlistEvidence(
        offers: id == 120467
            ? []
            : [
                WatchProvider.fromJson({
                  'id': id == 348 ? 8 : 350,
                  'providerName': id == 348 ? 'Netflix' : 'Apple TV',
                  'availabilityType': 'stream'
                })
              ],
        releases: id == 348
            ? []
            : [
                RegionalRelease(id == 120467 ? 3 : 4,
                    today.subtract(Duration(days: id == 120467 ? 2 : 1)), null)
              ]);
  }
}

class HomeWatchlistFixtureAuth extends GuidanceAuth {
  HomeWatchlistFixtureAuth({String? Function(String)? poster}) {
    final films = [
      WatchlistMovieDetails(
          id: 348, title: 'Alien', posterPath: poster?.call('alien')),
      WatchlistMovieDetails(
          id: 666277,
          title: 'Past Lives',
          posterPath: poster?.call('past-lives')),
      WatchlistMovieDetails(
          id: 120467,
          title: 'The Grand Budapest Hotel',
          posterPath: poster?.call('grand-budapest')),
    ];
    account = guideUser('fictional-home-watch-now').copyWith(movieWatchlist: [
      for (final film in films)
        WatchlistMovie(
            id: 'fixture-${film.id}',
            userId: 'fictional-home-watch-now',
            movieId: film.id,
            movie: film)
    ]);
  }
  @override
  Set<int> get cachedUserWatchProviderIds => {8, 350};
}
