import 'package:flixie_app/features/offline_library/data/offline_poster_store.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';

class _Image extends Fake implements FileInfo {}

class _Cache extends Fake implements BaseCacheManager {
  final lookups = <String>[];
  final downloads = <String>[];
  int active = 0, peak = 0;
  bool fail = false;

  @override
  Future<FileInfo?> getFileFromCache(String key,
      {bool ignoreMemCache = false}) async {
    lookups.add(key);
    return key.endsWith('/cached') ? _Image() : null;
  }

  @override
  Future<FileInfo> downloadFile(String url,
      {String? key,
      Map<String, String>? authHeaders,
      bool force = false}) async {
    downloads.add(url);
    active++;
    if (active > peak) peak = active;
    await Future<void>.delayed(Duration.zero);
    active--;
    if (fail) throw StateError('offline');
    return _Image();
  }

  @override
  Future<void> emptyCache() async {}
}

void main() {
  test('warms at most four posters together and rechecks only new paths',
      () async {
    final cache = _Cache();
    final posters = OfflinePosterStore(cache: cache);
    final paths = [null, '/cached', '/0', for (var i = 0; i < 9; i++) '/$i'];
    await posters.warm(paths, () => true);
    expect(cache.peak, 4);
    expect(cache.downloads, hasLength(9));
    expect(cache.lookups, hasLength(10));
    await posters.warm([...paths, '/new'], () => true);
    expect(cache.lookups, hasLength(11));
    expect(cache.downloads.last, endsWith('/new'));
    await posters.clear();
    await posters.warm(['/new'], () => true);
    expect(cache.lookups, hasLength(12));
  });

  test('a failed wave stops fan-out but a later refresh can retry', () async {
    final cache = _Cache()..fail = true;
    final posters = OfflinePosterStore(cache: cache);
    final paths = List.generate(210, (i) => '/$i');
    await posters.warm(paths, () => true);
    expect(cache.downloads, hasLength(4));
    cache.fail = false;
    await posters.warm(paths, () => true);
    expect(cache.downloads, hasLength(204));
    expect(cache.downloads.toSet(), hasLength(200));
    await posters.warm(['/ignored'], () => false);
    expect(cache.downloads, hasLength(204));
  });
}
