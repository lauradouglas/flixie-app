import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

/// A small private presentation copy, never authentication or watch availability.
/// Serial operations prevent logout clearing from being overtaken by an old save.
class WatchSoonStore {
  const WatchSoonStore();
  static Future<void> _queue = Future.value();
  static const maxItems = 100, maxBytes = 64 * 1024;
  static const maxAge = Duration(days: 7);

  static String _key(String scope, String owner) =>
      'watch_soon_v1:${sha256.convert(utf8.encode('$scope\n$owner'))}';

  static Future<T> _serial<T>(Future<T> Function() operation) {
    final result = _queue.then((_) => operation());
    _queue = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  Future<List<WatchlistMovieDetails>?> read(String scope, String owner,
          {DateTime? now}) =>
      _serial(() async {
        try {
          final prefs = await SharedPreferences.getInstance();
          final raw = prefs.getString(_key(scope, owner));
          if (raw == null || utf8.encode(raw).length > maxBytes) return null;
          final value = jsonDecode(raw) as Map<String, dynamic>;
          final savedAt = DateTime.parse(value['savedAt'] as String);
          final age = (now ?? DateTime.now()).difference(savedAt);
          if (value['version'] != 1 ||
              value['scope'] != scope ||
              value['owner'] != owner ||
              age > maxAge ||
              age < const Duration(minutes: -5)) {
            return null;
          }
          final rows = value['items'] as List;
          if (rows.length > maxItems) return null;
          final items = rows
              .map((row) => WatchlistMovieDetails.fromJson(
                  Map<String, dynamic>.from(row as Map)))
              .toList();
          if (items.any(
                  (movie) => movie.id <= 0 || movie.title.trim().isEmpty) ||
              items.map((movie) => movie.id).toSet().length != items.length) {
            return null;
          }
          return List.unmodifiable(items);
        } catch (_) {
          return null;
        }
      });

  Future<void> write(
          String scope, String owner, List<WatchlistMovieDetails> items,
          {required bool Function() isCurrent, DateTime? now}) =>
      _serial(() async {
        try {
          if (!isCurrent()) return;
          final prefs = await SharedPreferences.getInstance();
          if (!isCurrent()) return;
          final raw = jsonEncode({
            'version': 1,
            'scope': scope,
            'owner': owner,
            'savedAt': (now ?? DateTime.now()).toUtc().toIso8601String(),
            'items': [
              for (final movie in items)
                {
                  'id': movie.id,
                  'title': movie.title,
                  'posterPath': movie.posterPath,
                  'releaseDate': movie.releaseDate,
                }
            ],
          });
          if (items.length > maxItems || utf8.encode(raw).length > maxBytes) {
            await prefs.remove(_key(scope, owner));
            return;
          }
          await prefs.setString(_key(scope, owner), raw);
        } catch (_) {
          // A failed presentation cache must not fail a successful product action.
        }
      });

  Future<void> clear(String scope, String owner) => _serial(() async {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove(_key(scope, owner));
        } catch (_) {
          // Authentication and in-memory clearing remain independent of storage.
        }
      });
}
