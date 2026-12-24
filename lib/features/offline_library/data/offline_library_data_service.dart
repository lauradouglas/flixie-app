import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/features/watchlist/data/watchlist_data_service.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/features/watchlist/data/watchlist_batches.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/watch_provider.dart';
import '../models/offline_library_snapshot.dart';

typedef DiaryUpdate = ({
  List<MovieWatchEntry> entries,
  DateTime? checkpoint,
  bool complete,
});

/// Read-only access to the existing library APIs; no mutation queue is created.
class OfflineLibraryDataService {
  const OfflineLibraryDataService();
  Future<User> savedTitles(User owner,
          {required bool Function() current}) async =>
      (await const WatchlistDataService()
              .getSavedTitles(owner.id, current: current))
          .forSelection(owner);

  // The first page's server time is the next checkpoint. Never publish a
  // partial merge, or continue a previous account's request after a switch.
  Future<DiaryUpdate> diary(String userId, OfflineLibrarySnapshot previous,
      {required bool Function() current}) async {
    final reconciled = previous.diaryReconciledAt;
    // Reconcile related data (e.g. a removed review or changed companion)
    // periodically even if the parent watch entry was not itself edited.
    final since = reconciled != null &&
            DateTime.now().difference(reconciled) < const Duration(days: 1)
        ? previous.diaryCheckpoint
        : null;
    late final entries = <String, MovieWatchEntry>{
      if (since != null)
        for (final entry in previous.diary) entry.id: entry,
    };
    String? cursor;
    DateTime? checkpoint;
    final seen = <String>{};
    do {
      final data =
          await ApiClient.get('/users/$userId/movie/watches', queryParams: {
        'sync': '1',
        if (since != null) 'updatedAfter': since.toUtc().toIso8601String(),
        if (cursor != null) 'cursor': cursor,
      });
      if (!current()) throw StateError('Diary sync cancelled');
      if (data is List && cursor == null) {
        // Previous APIs ignore sync parameters and return the complete diary.
        entries.clear();
        for (final row in data) {
          final entry = MovieWatchEntry.fromJson(row as Map<String, dynamic>);
          if (entry.userId != userId) {
            throw const FormatException('Wrong diary owner');
          }
          if (!entry.removed) entries[entry.id] = entry;
        }
        break;
      }
      if (data is! Map ||
          data['userId'] != userId ||
          data['items'] is! List ||
          !data.containsKey('nextCursor') ||
          (data['items'] as List).length > 100) {
        throw const FormatException('Invalid diary page');
      }
      checkpoint ??= DateTime.parse(data['checkpoint'] as String).toUtc();
      final rows = data['items'] as List;
      if (since != null &&
          cursor == null &&
          rows.isEmpty &&
          data['nextCursor'] == null) {
        return (
          entries: previous.diary,
          checkpoint: checkpoint,
          complete: false
        );
      }
      for (final row in rows) {
        if (row is! Map<String, dynamic> ||
            row['userId'] != userId ||
            row['removed'] is! bool ||
            row['id'] is! String ||
            (row['id'] as String).isEmpty ||
            !seen.add(row['id'] as String)) {
          throw const FormatException('Invalid diary change');
        }
        final id = row['id'] as String;
        if (row['removed'] == true) {
          entries.remove(id);
        } else {
          final entry = MovieWatchEntry.fromJson(row);
          if (entry.movieId <= 0) {
            throw const FormatException('Missing diary film');
          }
          entries[id] = entry;
        }
      }
      cursor = data['nextCursor'] as String?;
      if (cursor != null && (rows.isEmpty || rows.last['id'] != cursor)) {
        throw const FormatException('Invalid diary cursor');
      }
    } while (cursor != null);
    final sorted = entries.values.toList()
      ..sort((a, b) {
        final order = (b.watchedAt ?? '').compareTo(a.watchedAt ?? '');
        return order != 0 ? order : b.id.compareTo(a.id);
      });
    return (
      entries: sorted,
      checkpoint: checkpoint,
      complete: since == null || checkpoint == null
    );
  }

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
