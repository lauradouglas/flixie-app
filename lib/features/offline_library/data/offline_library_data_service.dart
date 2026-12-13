import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/data/show_service.dart';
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
  Future<List<WatchProvider>> providers(
          OfflineSavedTitle title, String region) =>
      title.isShow
          ? ShowService.getShowWatchProviders(title.id, region)
          : MovieService().getMovieWatchProviders(title.id, region);
}
