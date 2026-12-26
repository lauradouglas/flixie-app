import 'package:flixie_app/core/api/api_client.dart';

const _collections = [
  'watchedMovies',
  'watchedShows',
  'movieWatchlist',
  'showWatchlist',
  'favoriteMovies',
  'favoriteShows',
  'favoritePeople',
  'favoriteGenres',
];

/// A library can change while the user is scrolling or another device writes.
/// Retry once from zero on revision drift. A failed read must never replace
/// the last complete offline snapshot.
Future<Map<String, dynamic>?> readLibrary(String path,
    {Map<String, String>? query, String? id, String? externalId}) async {
  final session = ApiClient.sessionGeneration;
  for (var attempt = 0; attempt < 2; attempt++) {
    Map<String, dynamic>? joined;
    var offset = 0;
    while (true) {
      final raw = await ApiClient.get(path, queryParams: {
        ...?query,
        if (offset != 0) 'offset': '$offset',
      });
      if (session != ApiClient.sessionGeneration) {
        throw StateError('Library session changed');
      }
      if (raw == null && offset == 0) return null;
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('Invalid profile');
      }
      final next = raw['nextLibraryOffset'];
      if (next == null &&
          joined == null &&
          raw['libraryPageRevision'] == null) {
        return raw;
      }
      if (raw['id'] == null ||
          (id != null && raw['id'] != id) ||
          (externalId != null && raw['externalId'] != externalId) ||
          (joined != null && joined['id'] != raw['id'])) {
        throw const FormatException('Library owner changed');
      }
      final revision = raw['libraryPageRevision'];
      if (query?['libraryInfo'] == 'revision' && revision is! String) {
        throw const FormatException('Missing library page revision');
      }
      if (joined != null && joined['libraryPageRevision'] != revision) break;
      if (joined == null && next == null) {
        throw const FormatException('Missing library continuation');
      }
      joined ??= {...raw, for (final key in _collections) key: <dynamic>[]};
      var longest = 0;
      for (final key in _collections) {
        final rows = raw[key];
        if (rows is! List ||
            rows.any((row) =>
                row is Map &&
                row['userId'] != null &&
                row['userId'] != raw['id'])) {
          throw const FormatException('Invalid library collection');
        }
        if (rows.length > longest) longest = rows.length;
        (joined[key] as List).addAll(rows);
      }
      if (next == null) {
        joined.remove('nextLibraryOffset');
        joined.remove('libraryPageRevision');
        if (revision != null) joined['libraryRevision'] = revision;
        return joined;
      }
      if (next is! int || longest == 0 || next != offset + longest) {
        throw const FormatException('Invalid library continuation');
      }
      offset = next;
    }
  }
  throw StateError('The library changed during refresh. Please try again.');
}
