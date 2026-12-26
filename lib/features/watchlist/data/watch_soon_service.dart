import 'package:flixie_app/core/api/collection_pages.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

class WatchSoonService {
  const WatchSoonService();

  Future<List<WatchlistMovieDetails>> load() async {
    final data = await getCollection('/users/me/watch-soon',
        fields: const ['items'], pageSize: 500);
    return (data['items'] as List)
        .map((row) => WatchlistMovieDetails.fromJson(
            Map<String, dynamic>.from(row['movie'] as Map)))
        .toList();
  }

  Future<void> set(int movieId, bool enabled) async {
    await ApiClient.put('/users/me/watch-soon/$movieId',
        body: {'enabled': enabled});
  }
}
