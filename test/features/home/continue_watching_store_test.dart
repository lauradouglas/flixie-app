import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/features/home/data/continue_watching_store.dart';
import 'continue_watching_summary_test.dart' show quickShow;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  final now = DateTime.utc(2026, 11, 14, 10);

  test('presentation copy survives a new store, scoped to account and API',
      () async {
    final store = ContinueWatchingStore(scope: 'fictional-local');
    await store.write('casey', [quickShow], isCurrent: () => true, now: now);
    final restored = await ContinueWatchingStore(scope: 'fictional-local')
        .read('casey', now: now);
    expect(restored!.single.isCached, true);
    expect(restored.single.quickProgress?.episodeId, 3);
    expect(await store.read('robin', now: now), isNull);
    expect(
        await ContinueWatchingStore(scope: 'fictional-other')
            .read('casey', now: now),
        isNull);
    expect(await store.read('casey', now: now.add(const Duration(days: 2))),
        isNull);
  });

  test('clear wins queued writes; stale generations cannot restore a copy',
      () async {
    final store = ContinueWatchingStore();
    var current = true;
    final write = store.write('casey', [quickShow], isCurrent: () => current);
    current = false;
    await write;
    expect(await store.read('casey'), isNull);
    await store.write('casey', [quickShow], isCurrent: () => true);
    store.syncOwner('casey');
    store.syncOwner(null);
    expect(await store.read('casey'), isNull);
  });

  test('fresh empty clears cards and cached rows cannot extend retention',
      () async {
    final store = ContinueWatchingStore();
    await store.write('casey', [quickShow], isCurrent: () => true);
    await store.write('casey', [], isCurrent: () => true);
    expect(await store.read('casey'), isEmpty);
    await store.write('casey', [quickShow.asCached()], isCurrent: () => true);
    expect(await store.read('casey'), isNull);
  });

  test('activity outside Home purges its old presentation copy', () async {
    final store = ContinueWatchingStore();
    store.syncOwner('casey', activity: 1);
    await store.write('casey', [quickShow], isCurrent: () => true);
    store.syncOwner('casey', activity: 2);
    expect(await store.read('casey'), isNull);
  });

  test('corrupt, oversized and future-dated copies are ignored', () async {
    final store = ContinueWatchingStore();
    await store.write('casey', [quickShow], isCurrent: () => true, now: now);
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getKeys().single;
    final valid = jsonDecode(prefs.getString(key)!) as Map<String, dynamic>;
    for (final raw in [
      '{broken',
      'x' * (ContinueWatchingStore.maxBytes + 1),
      jsonEncode({...valid, 'owner': 'robin'}),
      jsonEncode({
        ...valid,
        'savedAt': now.add(const Duration(hours: 1)).toIso8601String()
      }),
      jsonEncode({
        ...valid,
        'items': [quickShow.toJson(), quickShow.toJson()]
      }),
    ]) {
      await prefs.setString(key, raw);
      expect(await store.read('casey', now: now), isNull);
    }
  });
}
