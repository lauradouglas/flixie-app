import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watchlist_actions_controller.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../data/show_service.dart';

/// One in-flight operation per account and media key, even if a row scrolls away.
class SearchWatchlistController extends ChangeNotifier {
  final _pending = <(String, int)>{};
  bool _disposed = false;
  bool pending(String owner, int key) => _pending.contains((owner, key));

  static bool contains(User user, MovieShort title) => title.isShow
      ? user.displayShows?.any((e) =>
              e is Map && e['showId'] == title.id && e['removed'] != true) ??
          false
      : user.displayMovies
              ?.any((e) => e.movieId == title.id && e.removed != true) ??
          false;

  Future<bool> change(AuthProvider auth, MovieShort title,
      {required bool add}) async {
    final user = auth.dbUser;
    if (user == null) return false;
    final key = (user.id, title.homeKey);
    if (!_pending.add(key)) return false;
    notifyListeners();
    bool current() => auth.dbUser?.id == user.id;
    try {
      // A startup preview can omit a saved item. Resolve membership before mutating.
      if (!user.hasLibrarySnapshot && !await auth.ensureLibraryLoaded()) {
        throw StateError('Watchlist unavailable');
      }
      if (!current() || contains(auth.dbUser!, title) == add) return false;
      if (title.isShow) {
        if (add) {
          await ShowService.addToWatchlist(user.id, title.id);
        } else {
          await ShowService.removeFromWatchlist(user.id, title.id);
        }
        if (!current()) return false;
        auth.updateUserList(showWatchlist: [
          if (add)
            {
              'showId': title.id,
              'removed': false,
              'show': {
                'id': title.id,
                'name': title.name,
                'posterPath': title.poster,
                'firstAirDate': title.releaseDate
              }
            },
          ...?auth.dbUser!.showWatchlist
              ?.where((e) => e is! Map || e['showId'] != title.id),
        ]);
      } else {
        const actions = WatchlistActionsController.instance;
        WatchlistMovie? entry;
        if (add) {
          final row = await actions.addToWatchlist(user.id, title.id);
          entry = row.movie != null
              ? row
              : WatchlistMovie(
                  id: row.id,
                  userId: user.id,
                  movieId: title.id,
                  createdAt: row.createdAt,
                  updatedAt: row.updatedAt,
                  removed: false,
                  movie: WatchlistMovieDetails(
                      id: title.id,
                      title: title.name,
                      posterPath: title.poster,
                      releaseDate: title.releaseDate));
        } else {
          await actions.removeFromWatchlist(user.id, title.id);
        }
        if (!current()) return false;
        auth.updateUserList(movieWatchlist: [
          if (entry != null) entry,
          ...?auth.dbUser!.movieWatchlist?.where((e) => e.movieId != title.id),
        ]);
      }
      auth.markChanged(ActivityArea.watchlist);
      return true;
    } finally {
      _pending.remove(key);
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
