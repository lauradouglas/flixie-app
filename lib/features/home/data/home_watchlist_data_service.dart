import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/movies/models/regional_title_info.dart';
import 'package:flixie_app/models/watch_provider.dart';
import '../models/home_watchlist_pick.dart';

typedef HomeAvailability = ({
  Set<int> providers,
  Map<int, HomeWatchlistEvidence> evidence,
});

class HomeWatchlistDataService {
  const HomeWatchlistDataService();

  Future<HomeAvailability> load(
      String owner, String region, List<int> ids) async {
    final response = await ApiClient.post('/users/me/home-watchlist-picks',
        body: {'movieIds': ids, 'region': region});
    if (response is! Map ||
        response['userId'] != owner ||
        response['region'] != region) {
      throw const FormatException(
          'Availability belongs to another viewer or region');
    }
    final evidence = <int, HomeWatchlistEvidence>{};
    for (final row in (response['items'] as List).whereType<Map>()) {
      final id = row['movieId'];
      if (id is! int || !ids.contains(id)) continue;
      final offers = (row['offers'] as List)
          .whereType<Map<String, dynamic>>()
          .map(WatchProvider.fromJson)
          .toList();
      final info = RegionalTitleData.fromJson({
        'releases': row['releases'],
        'region': region,
        'certifications': const []
      }, region);
      evidence[id] =
          HomeWatchlistEvidence(offers: offers, releases: info.releases);
    }
    return (
      providers:
          (response['selectedProviders'] as List).whereType<int>().toSet(),
      evidence: evidence
    );
  }
}
