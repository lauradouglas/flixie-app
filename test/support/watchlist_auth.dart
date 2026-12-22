import 'package:flutter/material.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flixie_app/models/watch_provider.dart';

class TestAuth extends ChangeNotifier implements AuthProvider {
  @override
  AuthStatus get status => AuthStatus.authenticated;
  @override
  bool get termsVerified => true;
  @override
  bool get activityIncludesRefreshedProfile => false;

  // Like AuthProvider, keep library references stable between edits.
  List<int> _ids = [1];
  List<int> get ids => _ids;
  set ids(List<int> value) {
    _ids = value;
    _user = null;
  }

  User? _user;
  final providerRequests = <List<int>>[];
  final showProviderRequests = <int>[];
  @override
  Map<int, List<WatchProvider>> get cachedWatchProvidersByShowId =>
      {for (final id in showProviderRequests) id: []};
  Future<void>? providerGate;
  @override
  int activityVersion = 0;
  @override
  int friendDataVersion = 0;
  @override
  User get dbUser => _user ??= User(
      id: 'viewer',
      username: 'Me',
      email: '',
      iconColorId: 0,
      completedSetup: true,
      darkMode: true,
      showWatchlist: const [],
      watchedMovies: const [],
      watchedShows: const [],
      favoriteMovies: const [],
      favoriteShows: const [],
      favoritePeople: const [],
      favoriteGenres: const [],
      movieWatchlist: ids
          .map((id) => WatchlistMovie(
              id: '$id',
              userId: 'viewer',
              movieId: id,
              movie: WatchlistMovieDetails(id: id, title: 'Film $id')))
          .toList());
  @override
  Map<int, List<WatchProvider>> get cachedWatchProvidersByMovieId =>
      {for (final id in ids) id: []};
  @override
  Set<int> get cachedUserWatchProviderIds => {};
  @override
  Future<void> ensureWatchProviderCache(
      {Iterable<int>? movieIds, Iterable<int> showIds = const []}) async {
    if (movieIds != null && movieIds.isNotEmpty) {
      providerRequests.add(movieIds.toList());
    }
    showProviderRequests.addAll(showIds);
    await providerGate;
  }

  @override
  Future<void> refreshUserData() async {
    notifyListeners();
  }

  void notifyOnly() => notifyListeners();
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
