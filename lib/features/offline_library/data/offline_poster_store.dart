import 'dart:io';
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

  Future<void> warm(Iterable<String?> paths, bool Function() isCurrent) async {
    final urls = paths.map(url).whereType<String>().toSet().take(200);
    for (final key in urls) {
      if (!isCurrent()) return;
      try {
        if (await _cache.getFileFromCache(key) == null) {
          await _cache.downloadFile(key).timeout(const Duration(seconds: 10));
        }
        if (!isCurrent()) {
          await _cache.removeFile(key);
          return;
        }
      } catch (_) {
        return;
      } // Stop on a connection failure instead of retrying 200 images.
    }
  }

  Future<void> clear() => _cache.emptyCache();
}
