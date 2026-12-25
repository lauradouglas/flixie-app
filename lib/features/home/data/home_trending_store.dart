import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/user.dart';

/// One bounded copy of public cards for a subsequent cold launch. This never
/// supplies membership, friend activity or the freshness of a network read.
class HomeTrendingStore {
  static const _key = 'home_trending_v1';
  static const _maxBytes = 64 * 1024;
  static const _maxAge = Duration(hours: 24);

  static String scope(User user) => sha256
      .convert(utf8.encode(jsonEncode([
        ApiClient.baseUrl,
        user.id,
        user.countryId,
        user.watchProviderRegion
      ])))
      .toString();

  static Future<List<MovieShort>?> read(String scope, {DateTime? now}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || utf8.encode(raw).length > _maxBytes) return null;
      final saved = jsonDecode(raw) as Map<String, dynamic>;
      if (saved['scope'] != scope) return null;
      final age = (now ?? DateTime.now())
          .difference(DateTime.parse(saved['savedAt'] as String));
      if (age.isNegative || age >= _maxAge) return null;
      final rows = saved['items'] as List;
      if (rows.isEmpty || rows.length > 12) return null;
      final ids = <int>{};
      final movies =
          rows.cast<Map<String, dynamic>>().map(MovieShort.fromJson).toList();
      if (movies.any((movie) =>
          movie.isShow ||
          movie.id <= 0 ||
          !ids.add(movie.id) ||
          movie.name.trim().isEmpty)) {
        return null;
      }
      return List.unmodifiable(movies);
    } catch (_) {
      return null;
    }
  }

  static Future<void> write(String scope, List<MovieShort> movies,
      {required bool Function() isCurrent, DateTime? now}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!isCurrent()) return;
      final raw = jsonEncode({
        'scope': scope,
        'savedAt': (now ?? DateTime.now()).toUtc().toIso8601String(),
        'items': [
          for (final movie in movies.take(12))
            {
              'id': movie.id,
              'name': movie.name,
              'mediaType': movie.mediaType,
              'poster': movie.poster,
              'backdropPath': movie.backdropPath,
              'runtime': movie.runtime,
              'genres': movie.genres,
              'releaseDate': movie.releaseDate,
              'overview': movie.overview,
              'tagline': movie.tagline,
              'voteAverage': movie.voteAverage,
              'trailer': movie.trailer?.toJson(),
            }
        ]
      });
      if (movies.isEmpty || utf8.encode(raw).length > _maxBytes) {
        await prefs.remove(_key);
      } else {
        await prefs.setString(_key, raw);
      }
    } catch (_) {
      // An unavailable or full preference store must not interrupt Home.
    }
  }
}
