import 'package:flixie_app/features/movies/data/show_service.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import '../models/flixie_pick.dart';

/// Reuses the existing media-specific APIs and idempotent watch-log endpoint.
class PickCollectionService {
  const PickCollectionService();
  Future<void> save(String owner, FlixiePickFilm film, String choice,
      int? rating, String draftId) async {
    if (choice == 'watched' && !film.isShow) {
      await UserService.logMovieWatch(
          owner,
          LogMovieWatchRequest(
              draftId: draftId,
              movieId: film.mediaId,
              watchedAt: null,
              rating: rating?.toDouble(),
              recommended: null,
              notes: '',
              watchedAtCinema: false));
    } else if (choice == 'watchlist') {
      if (film.isShow) {
        await ShowService.addToWatchlist(owner, film.mediaId);
      } else {
        await UserService.addToWatchlist(owner, film.mediaId);
      }
    } else {
      throw ArgumentError('Unsupported article choice');
    }
  }
}
