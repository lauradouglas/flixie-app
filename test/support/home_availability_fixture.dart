import 'package:flixie_app/features/home/data/home_watchlist_data_service.dart';
import 'package:flixie_app/features/home/models/home_watchlist_pick.dart';

abstract class FixtureAvailability extends HomeWatchlistDataService {
  Future<HomeWatchlistEvidence> evidence(int id, String region);
  @override
  Future<HomeAvailability> load(
      String owner, String region, List<int> ids) async {
    return (
      providers: {1},
      evidence: {for (final id in ids) id: await evidence(id, region)}
    );
  }
}
