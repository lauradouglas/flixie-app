import 'package:flutter/foundation.dart';

import 'package:flixie_app/models/movie_list.dart';
import 'package:flixie_app/models/movie_list_movie.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/core/api/api_client.dart';

class MovieListsProvider extends ChangeNotifier {
  MovieListsProvider({
    required this.userId,
  })  : _listsVersion = _metadataVersions[userId] ?? 0,
        lists = List<MovieList>.from(
          _listCache[userId]?.isFresh == true
              ? _listCache[userId]!.lists
              : const <MovieList>[],
        );

  static final Map<String, _CachedMovieLists> _listCache = {};
  static final Map<String, int> _metadataVersions = {};
  int _listsVersion;
  int get metadataVersion => _metadataVersions[userId] ?? 0;

  static void invalidateListMetadata(String userId) {
    _listCache.remove(userId);
    _metadataVersions[userId] = (_metadataVersions[userId] ?? 0) + 1;
  }

  final String userId;

  List<MovieList> lists;
  final Map<String, List<MovieListMovie>> listMovies = {};

  bool isLoading = false;
  String? error;
  Future<void>? _loadFuture;
  bool _disposed = false;
  final Map<String, int> _itemVersions = {};
  void _publish() {
    if (!_disposed) notifyListeners();
  }

  void _invalidateItems(String listId) {
    _itemVersions[listId] = (_itemVersions[listId] ?? 0) + 1;
    isLoading = false;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> loadLists() async {
    if (_loadFuture != null) return _loadFuture!;
    final future = _loadLists();
    _loadFuture = future;
    await future;
    _loadFuture = null;
  }

  Future<void> _loadLists() async {
    if (_disposed) return;
    final version = metadataVersion;
    isLoading = lists.isEmpty;
    error = null;
    _publish();
    try {
      final loaded = await UserService.getMovieLists(userId);
      if (_disposed) return;
      if (version != metadataVersion) {
        await _loadLists();
        return;
      }
      _listsVersion = version;
      lists = loaded;
      _updateListCache();
    } catch (e) {
      error = _friendlyError(e);
    } finally {
      isLoading = false;
      _publish();
    }
  }

  Future<void> ensureListsLoaded() async {
    if (lists.isNotEmpty) return;
    if (_loadFuture != null) await _loadFuture;
    if (lists.isEmpty && error == null) await loadLists();
  }

  /// Never reopen a stale collaborator selection while the post-save
  /// refresh is in flight or after it failed.
  Future<MovieList?> listForEditing(String id) async {
    if (_listsVersion != metadataVersion) await loadLists();
    if (_disposed || _listsVersion != metadataVersion) return null;
    return lists.where((item) => item.id == id && item.isOwner).firstOrNull;
  }

  void _updateListCache() {
    if (_listsVersion != metadataVersion) return;
    _listCache[userId] = _CachedMovieLists(
      List<MovieList>.unmodifiable(lists),
      DateTime.now(),
    );
  }

  Future<MovieList?> createList(
    String name, {
    String? description,
    String visibility = ListVisibility.private,
    String? coverImageUrl,
    String whoCanAddMovies = 'owner',
    String scope = ListScope.personal,
    String? groupId,
    List<String> collaboratorIds = const [],
  }) async {
    try {
      final created = await UserService.createMovieList(
        userId,
        CreateMovieListRequest(
          name: name,
          description: description,
          visibility: visibility,
          coverImageUrl: coverImageUrl,
          whoCanAddMovies: whoCanAddMovies,
          scope: scope,
          groupId: groupId,
          collaboratorIds: collaboratorIds,
        ),
      );
      lists = [...lists, created]
        ..sort((a, b) => (a.createdAt ?? '').compareTo(b.createdAt ?? ''));
      // The create response omits collaborators. Fetch them before editing.
      if (scope == ListScope.friends) {
        invalidateListMetadata(userId);
      } else {
        _updateListCache();
      }
      _publish();
      return created;
    } catch (e) {
      error = _friendlyError(e);
      _publish();
      return null;
    }
  }

  Future<MovieListEditReceipt?> renameList(
    String listId,
    String name, {
    String? description,
    String? visibility,
    String? coverImageUrl,
    String? whoCanAddMovies,
    String? scope,
    String? groupId,
    List<String>? collaboratorIds,
  }) async {
    try {
      final receipt = await UserService.renameMovieList(
        userId,
        listId,
        UpdateMovieListRequest(
          name: name,
          description: description,
          visibility: visibility,
          coverImageUrl: coverImageUrl,
          whoCanAddMovies: whoCanAddMovies,
          scope: scope,
          groupId: groupId,
          collaboratorIds: collaboratorIds,
        ),
      );
      invalidateListMetadata(userId);
      return receipt;
    } catch (e) {
      error = _friendlyError(e);
      _publish();
      return null;
    }
  }

  Future<bool> deleteList(String listId) async {
    try {
      await UserService.deleteMovieList(userId, listId);
      lists = lists.where((l) => l.id != listId).toList();
      _updateListCache();
      listMovies.remove(listId);
      _publish();
      return true;
    } catch (e) {
      error = _friendlyError(e);
      _publish();
      return false;
    }
  }

  Future<void> loadListMovies(String listId) async {
    if (_disposed) return;
    final version = (_itemVersions[listId] ?? 0) + 1;
    _itemVersions[listId] = version;
    bool current() => !_disposed && _itemVersions[listId] == version;
    isLoading = true;
    error = null;
    _publish();
    try {
      final result = await UserService.getMovieListMovies(userId, listId);
      if (current()) listMovies[listId] = result;
    } catch (e) {
      if (current()) error = _friendlyError(e);
    } finally {
      if (current()) {
        isLoading = false;
        _publish();
      }
    }
  }

  Future<bool> addMovieToList(String listId, int movieId) async {
    if (_disposed) return false;
    try {
      final entry = await UserService.addMovieToList(userId, listId, movieId);
      if (_disposed) return false;
      _invalidateItems(listId);
      final current = List<MovieListMovie>.from(listMovies[listId] ?? []);
      current.removeWhere((e) => _entryMatchesMovie(e, movieId));
      current.insert(0, entry);
      listMovies[listId] = current;
      _publish();
      return true;
    } catch (e) {
      error = _friendlyError(e);
      _publish();
      return false;
    }
  }

  Future<bool> addShowToList(String listId, int showId,
      {bool refreshItems = true}) async {
    if (_disposed) return false;
    try {
      await UserService.addShowToList(userId, listId, showId);
      if (_disposed) return false;
      _invalidateItems(listId);
      // The membership picker owns no item rows. The list-detail add sheet
      // still needs the full rows to disable titles as they are added.
      if (refreshItems) await loadListMovies(listId);
      return true;
    } catch (e) {
      error = _friendlyError(e);
      _publish();
      return false;
    }
  }

  Future<bool> removeMovieFromList(String listId, int movieId) async {
    if (_disposed) return false;
    try {
      await UserService.removeMovieFromList(userId, listId, movieId);
      if (_disposed) return false;
      _invalidateItems(listId);
      final current = List<MovieListMovie>.from(listMovies[listId] ?? []);
      current.removeWhere((e) => _entryMatchesMovie(e, movieId));
      listMovies[listId] = current;
      _publish();
      return true;
    } catch (e) {
      error = _friendlyError(e);
      _publish();
      return false;
    }
  }

  Future<bool> removeShowFromList(String listId, int showId) async {
    if (_disposed) return false;
    try {
      await UserService.removeShowFromList(userId, listId, showId);
      if (_disposed) return false;
      _invalidateItems(listId);
      final current = List<MovieListMovie>.from(listMovies[listId] ?? []);
      current.removeWhere((e) => _entryMatchesShow(e, showId));
      listMovies[listId] = current;
      _publish();
      return true;
    } catch (e) {
      error = _friendlyError(e);
      _publish();
      return false;
    }
  }

  Future<List<MovieList>> getListsContainingMedia(int mediaId,
      {bool isShow = false}) async {
    error = null;
    try {
      final containing = await UserService.getMyListsContainingMedia(
        userId,
        mediaId,
        isShow: isShow,
        lists: lists,
      );
      return containing.where((list) => !list.removed).toList(growable: false);
    } catch (e) {
      error = _friendlyError(e);
      _publish();
      rethrow;
    }
  }

  String _friendlyError(Object e) {
    if (e is ApiException) {
      final msg = e.message.toLowerCase();
      if (e.statusCode == 409 ||
          msg.contains('duplicate') ||
          msg.contains('already exists')) {
        return 'A list with that name already exists.';
      }
      return e.message;
    }
    return e.toString();
  }

  bool _entryMatchesMovie(MovieListMovie entry, int movieId) {
    return entry.movieId == movieId || entry.movie?.id == movieId;
  }

  bool _entryMatchesShow(MovieListMovie entry, int showId) {
    return entry.showId == showId || entry.show?.id == showId;
  }
}

class _CachedMovieLists {
  const _CachedMovieLists(this.lists, this.cachedAt);

  static const maxAge = Duration(minutes: 5);
  final List<MovieList> lists;
  final DateTime cachedAt;

  bool get isFresh => DateTime.now().difference(cachedAt) < maxAge;
}
