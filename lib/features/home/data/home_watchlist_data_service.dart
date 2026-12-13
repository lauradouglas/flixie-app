import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/data/regional_title_info_service.dart';
import 'package:flixie_app/features/movies/domain/release_status.dart';
import 'package:flixie_app/features/movies/models/regional_title_info.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import '../models/home_watchlist_pick.dart';

/// Uses existing public metadata caches; Home introduces no backend contract.
class HomeWatchlistDataService {
  const HomeWatchlistDataService();
  Future<Set<int>> selectedProviders(String userId) async =>
      (await UserService.getUserWatchProviders(userId))
          .map((p) => p.id)
          .toSet();

  Future<HomeWatchlistEvidence> evidence(int id, String region) async {
    final offers = MovieService()
        .getMovieWatchProviders(id, region)
        .then<List<WatchProvider>?>((value) => value)
        .catchError((Object _) => null);
    final releases = const RegionalTitleInfoService()
        .load(id, false, region)
        .then<List<RegionalRelease>?>((json) {
      final rows = (json['releases'] as List)
          .where((row) =>
              row is Map &&
              releaseCalendarDate(row['date']?.toString()) != null)
          .toList();
      return RegionalTitleData.fromJson({...json, 'releases': rows}, region)
          .releases;
    }).catchError((Object _) => null);
    final loadedOffers = await offers;
    return HomeWatchlistEvidence(
        offers: loadedOffers, releases: await releases);
  }
}
