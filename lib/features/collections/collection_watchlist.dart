import 'dart:math' as math;

import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/utils/request_batches.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/features/watchlist/data/watchlist_batches.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

/// Returns only confirmed saves. The sheet keeps every other selection for
/// retry. Never replay a failed bulk write through the single-film endpoint.
Future<Map<int, WatchlistMovie>> saveCollectionFilms(
  String owner,
  Iterable<int> selected, {
  required int? batchSize,
  required bool Function() isCurrent,
}) async {
  final ids = selected.toSet().toList();
  final saved = <int, WatchlistMovie>{};
  if (batchSize == null || batchSize <= 0) {
    // Servers without the receipt capability use the original write path.
    await runRequestBatches(ids, isCurrent: isCurrent, run: (id) async {
      try {
        final entry = await UserService.addToWatchlist(owner, id);
        if (isCurrent() &&
            entry.userId == owner &&
            entry.movieId == id &&
            entry.id.isNotEmpty &&
            entry.removed != true) {
          saved[id] = entry;
        }
      } catch (_) {
        // Retry only this film.
      }
    });
    return isCurrent() ? saved : {};
  }

  final size = math.min(batchSize, watchlistBatchSize);
  for (var start = 0; start < ids.length; start += size) {
    if (!isCurrent()) return {};
    final page = ids.sublist(start, math.min(start + size, ids.length));
    try {
      final data = await ApiClient.post(
        '/users/${Uri.encodeComponent(owner)}/movies/watchlist?receipt=true',
        logRequestBody: false,
        body: {'movieIds': page},
      );
      if (!isCurrent()) return {};
      saved.addAll(_confirmedFilms(owner, page, data));
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) break;
    } catch (_) {
      // A failed or malformed page cannot erase successes in other pages.
    }
  }
  return isCurrent() ? saved : {};
}

Map<int, WatchlistMovie> _confirmedFilms(
    String owner, List<int> ids, dynamic data) {
  const invalid = FormatException('Invalid collection watchlist receipt');
  if (data case {'saved': List rows, 'failedMovieIds': List failed}) {
    final remaining = ids.toSet();
    final saved = <int, WatchlistMovie>{};
    for (final row in rows) {
      if (row is! Map<String, dynamic> ||
          row['userId'] != owner ||
          row['id'] is! String ||
          (row['id'] as String).isEmpty ||
          row['removed'] != false ||
          row['movieId'] is! int ||
          !remaining.remove(row['movieId'])) {
        throw invalid;
      }
      final entry = WatchlistMovie.fromJson(row);
      saved[entry.movieId] = entry;
    }
    if (failed.every((id) => id is int && remaining.remove(id)) &&
        remaining.isEmpty) {
      return saved;
    }
  }
  throw invalid;
}
