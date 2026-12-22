import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/features/watchlist/data/watchlist_batches.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/watch_provider.dart';
import '../models/offline_library_snapshot.dart';

/// Read-only access to the existing library APIs; no mutation queue is created.
class OfflineLibraryDataService {
  const OfflineLibraryDataService();
  Future<List<MovieWatchEntry>> diary(String userId) =>
      UserService.getUserMovieWatches(userId);
  Future<List<WatchProvider>> selectedProviders(String userId) =>
      UserService.getUserWatchProviders(userId);
  Future<Map<String, List<WatchProvider>>> providers(
      List<OfflineSavedTitle> titles, String region) async {
    final offers = await readProviderBatch(region, [
      for (final title in titles)
        (mediaType: title.isShow ? 'show' : 'movie', id: title.id),
    ]);
    return {
      for (final entry in offers.entries)
        '${entry.key.mediaType}:${entry.key.id}': entry.value,
    };
  }
}
