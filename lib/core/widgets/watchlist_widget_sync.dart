import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flixie_app/models/user.dart';

/// Most profile copies share both lists. When a reload returns fresh objects,
/// compare the saved items before parsing dates or building a widget payload.
bool watchlistWidgetInputsChanged(User? previous, User? current) {
  if (previous == null || current == null || previous.id != current.id) {
    return true;
  }
  final before = previous.movieWatchlist, after = current.movieWatchlist;
  if (!identical(before, after)) {
    if (before == null || after == null || before.length != after.length) {
      return true;
    }
    for (var i = 0; i < before.length; i++) {
      final a = before[i], b = after[i];
      if (identical(a, b)) continue;
      if (a.movieId != b.movieId ||
          a.removed != b.removed ||
          a.createdAt != b.createdAt ||
          a.movie?.title != b.movie?.title ||
          a.movie?.posterPath != b.movie?.posterPath) {
        return true;
      }
    }
  }
  return !identical(previous.showWatchlist, current.showWatchlist) &&
      !const DeepCollectionEquality()
          .equals(previous.showWatchlist, current.showWatchlist);
}

/// Matches the watchlist's default (recently saved) order, including TV shows.
List<Map<String, dynamic>> watchlistWidgetItems(User? user) {
  // Keep only four distinct saves, even when a library contains duplicates.
  final recent =
      <({String id, DateTime added, String title, String? poster})>[];
  final fallback = DateTime(1970);
  void consider(String id, Object? createdAt, String title, String? poster) {
    final added = DateTime.tryParse(createdAt?.toString() ?? '') ?? fallback;
    final duplicate = recent.indexWhere((item) => item.id == id);
    if (duplicate >= 0) {
      if (!added.isAfter(recent[duplicate].added)) return;
      recent.removeAt(duplicate);
    }
    var index = 0;
    while (index < recent.length) {
      final other = recent[index];
      final order = added.compareTo(other.added);
      if (order > 0 || (order == 0 && id.compareTo(other.id) < 0)) break;
      index++;
    }
    if (index == 4) return;
    recent.insert(index, (id: id, added: added, title: title, poster: poster));
    if (recent.length > 4) recent.removeLast();
  }

  for (final item in user?.movieWatchlist ?? const []) {
    if (item.removed == true) continue;
    consider('movie-${item.movieId}', item.createdAt,
        item.movie?.title ?? 'Film', item.movie?.posterPath);
  }
  for (final raw in user?.showWatchlist ?? const []) {
    if (raw is! Map || raw['removed'] == true || raw['watched'] == true) {
      continue;
    }
    final show = raw['show'];
    consider(
        'show-${raw['showId']}',
        raw['createdAt'],
        show?['title'] ?? show?['name'] ?? 'TV show',
        show?['posterPath'] ?? show?['poster_path']);
  }
  return [
    for (final item in recent)
      {'id': item.id, 'title': item.title, 'poster': item.poster},
  ];
}

class WatchlistWidgetSync {
  static const channel = MethodChannel('flixie/watchlist_widget');
  Map<String, Object?>? _last;

  void sync(User? user) {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.android)) {
      return;
    }
    final payload = {'account': user?.id, 'items': watchlistWidgetItems(user)};
    if (const DeepCollectionEquality().equals(_last, payload)) return;
    _last = payload;
    channel.invokeMethod<void>('sync', payload).catchError((Object error) {
      // A missing extension or temporary platform failure must not break auth.
      if (identical(_last, payload)) _last = null;
      debugPrint('Watchlist widget could not refresh: $error');
    });
  }
}
