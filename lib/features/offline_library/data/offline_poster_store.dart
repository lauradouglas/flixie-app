import 'dart:io';
import 'package:flixie_app/core/utils/request_batches.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Public portrait artwork has a separate bounded cache. Offline readers only
/// read files: a missing image never starts a network request.
class OfflinePosterStore {
  OfflinePosterStore({BaseCacheManager? cache}) : _injected = cache;
  static final _shared = CacheManager(Config('flixie-offline-posters-v1',
      stalePeriod: const Duration(days: 365), maxNrOfCacheObjects: 200));
  final BaseCacheManager? _injected;
  BaseCacheManager get _cache => _injected ?? _shared;
  String? url(String? path) => path == null || path.isEmpty
      ? null
      : path.startsWith('https://')
          ? path
          : 'https://image.tmdb.org/t/p/w342$path';
  Future<File?> read(String? path) async {
    final key = url(path);
    if (key == null) return null;
    try {
      return (await _cache.getFileFromCache(key))?.file;
    } catch (_) {
      return null;
    }
  }

  // Remember only successful lookups for the current working set. Aborted or
  // missing artwork is eligible for another attempt on a later refresh.
  final _prepared = <String>{};
  int _generation = 0;

  Future<void> warm(Iterable<String?> paths, bool Function() isCurrent) async {
    if (!isCurrent()) return;
    final generation = ++_generation;
    final urls = paths.map(url).whereType<String>().toSet().take(200).toSet();
    _prepared.retainAll(urls);
    bool current() => generation == _generation && isCurrent();
    var failed = false;
    await runRequestBatches(urls.difference(_prepared).toList(),
        isCurrent: () => !failed && current(),
        run: (key) async {
          try {
            final cached = await _cache.getFileFromCache(key);
            if (!current() || failed) return;
            if (cached == null) {
              await _cache
                  .downloadFile(key)
                  .timeout(const Duration(seconds: 10));
              if (!current()) {
                if (!isCurrent()) await _cache.removeFile(key);
                return;
              }
            }
            _prepared.add(key);
          } catch (_) {
            failed = true;
          }
        });
  }

  Future<void> clear() {
    _generation++;
    _prepared.clear();
    return _cache.emptyCache();
  }
}
