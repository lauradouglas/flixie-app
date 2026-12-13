import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/watchlist/data/watch_soon_service.dart';
import 'package:flixie_app/features/watchlist/data/watch_soon_store.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

const alien = WatchlistMovieDetails(id: 348, title: 'Alien');
const odyssey = WatchlistMovieDetails(id: 301, title: 'The Odyssey');

class HeldSoon extends WatchSoonService {
  final reads = <Completer<List<WatchlistMovieDetails>>>[];
  bool failWrites = false;
  @override
  Future<List<WatchlistMovieDetails>> load() {
    final read = Completer<List<WatchlistMovieDetails>>();
    reads.add(read);
    return read.future;
  }

  @override
  Future<void> set(int id, bool enabled) async {
    if (failWrites) throw StateError('Fictional failed save');
  }
}

class HeldStore extends WatchSoonStore {
  final gate = Completer<List<WatchlistMovieDetails>?>();
  @override
  Future<List<WatchlistMovieDetails>?> read(String scope, String owner,
          {DateTime? now}) =>
      gate.future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const store = WatchSoonStore();
  setUp(() async {
    await store.read('drain', 'drain');
    SharedPreferences.setMockInitialValues({});
  });

  test('presentation copy restores only its owner/environment and expires',
      () async {
    final now = DateTime.utc(2026, 11, 14);
    await store.write('local', 'casey', [alien],
        now: now, isCurrent: () => true);
    expect(
        (await store.read('local', 'casey', now: now))!.single.title, 'Alien');
    expect(await store.read('production', 'casey', now: now), isNull);
    expect(await store.read('local', 'robin', now: now), isNull);
    expect(
        await store.read('local', 'casey',
            now: now.add(const Duration(days: 8))),
        isNull);
    expect(
        await store.read('local', 'casey',
            now: now.subtract(const Duration(hours: 1))),
        isNull);
    await store.clear('local', 'casey');
    expect(await store.read('local', 'casey', now: now), isNull);
  });

  test('invalid/oversized copies and obsolete writes cannot restore a card',
      () async {
    await store.write('local', 'casey', [alien], isCurrent: () => false);
    expect(await store.read('local', 'casey'), isNull);
    await store.write('local', 'casey', [alien], isCurrent: () => true);
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getKeys().single;
    await prefs.setString(key, '{broken');
    expect(await store.read('local', 'casey'), isNull);
    await store.write(
        'local',
        'casey',
        [
          for (var i = 1; i <= 101; i++)
            WatchlistMovieDetails(id: i, title: 'Film $i')
        ],
        isCurrent: () => true);
    expect(await store.read('local', 'casey'), isNull);
    await store.write('local', 'casey', [alien, alien], isCurrent: () => true);
    expect(await store.read('local', 'casey'), isNull);
  });

  test('a queued logout clear wins over an earlier queued save', () async {
    final write = store.write('local', 'casey', [alien], isCurrent: () => true);
    final clear = store.clear('local', 'casey');
    await Future.wait([write, clear]);
    expect(await store.read('local', 'casey'), isNull);
  });

  test('account readiness starts the read before a surface activates',
      () async {
    final service = HeldSoon();
    final controller = WatchSoonController(service: service, scope: 'local')
      ..syncUser('casey', 0);
    addTearDown(controller.dispose);
    await Future<void>.delayed(Duration.zero);
    expect(service.reads.length, 1);
    controller.activate();
    await Future<void>.delayed(Duration.zero);
    expect(service.reads.length, 1);
    service.reads.single.complete([alien]);
    await Future<void>.delayed(Duration.zero);
    expect(controller.items.single.id, alien.id);
  });

  test('saved cue appears during a slow refresh and survives a transient error',
      () async {
    await store.write('local', 'casey', [alien], isCurrent: () => true);
    final service = HeldSoon();
    final controller = WatchSoonController(service: service, scope: 'local')
      ..syncUser('casey', 0);
    addTearDown(controller.dispose);
    await Future<void>.delayed(Duration.zero);
    expect(controller.loading, true);
    expect(controller.loaded, true);
    expect(controller.items.single.title, 'Alien');
    service.reads.single.completeError(StateError('Slow connection'));
    await Future<void>.delayed(Duration.zero);
    expect(controller.items.single.title, 'Alien');
    expect(controller.error, isNotNull);
    final refreshed = controller.refresh();
    service.reads.last.complete([odyssey]);
    await Future<void>.delayed(Duration.zero);
    await refreshed;
    expect(controller.items.single.title, 'The Odyssey');
    expect((await store.read('local', 'casey'))!.single.id, odyssey.id);
  });

  test('fresh empty response defeats a late saved copy', () async {
    final service = HeldSoon(), cache = HeldStore();
    final controller =
        WatchSoonController(service: service, store: cache, scope: 'local')
          ..syncUser('casey', 0);
    addTearDown(controller.dispose);
    await Future<void>.delayed(Duration.zero);
    service.reads.single.complete([]);
    await Future<void>.delayed(Duration.zero);
    cache.gate.complete([alien]);
    await Future<void>.delayed(Duration.zero);
    expect(controller.loaded, true);
    expect(controller.items, isEmpty);
  });

  test('successful logging and removal cannot return after reopening',
      () async {
    await store.write('local', 'casey', [alien, odyssey],
        isCurrent: () => true);
    final service = HeldSoon();
    final controller = WatchSoonController(service: service, scope: 'local')
      ..syncUser('casey', 0);
    await Future<void>.delayed(Duration.zero);
    controller.watchLogged(alien.id);
    expect(controller.contains(alien.id), false);
    service.reads.first.complete([alien, odyssey]);
    await Future<void>.delayed(Duration.zero);
    expect(controller.contains(alien.id), false);
    expect(service.reads.length, 2);
    service.reads.last.complete([odyssey]);
    await Future<void>.delayed(Duration.zero);
    expect(await controller.set(odyssey, false), true);
    await Future<void>.delayed(Duration.zero);
    expect(await store.read('local', 'casey'), isEmpty);
    controller.dispose();
    final nextService = HeldSoon();
    final next = WatchSoonController(service: nextService, scope: 'local')
      ..syncUser('casey', 0);
    addTearDown(next.dispose);
    await Future<void>.delayed(Duration.zero);
    expect(next.loaded, true);
    expect(next.items, isEmpty);
    nextService.reads.single.complete([]);
    await Future<void>.delayed(Duration.zero);
  });

  test('watchlist removal invalidates pending data and persisted priority',
      () async {
    await store.write('local', 'casey', [alien], isCurrent: () => true);
    final service = HeldSoon();
    final controller = WatchSoonController(service: service, scope: 'local')
      ..syncUser('casey', 0, savedFilmIds: {alien.id});
    addTearDown(controller.dispose);
    await Future<void>.delayed(Duration.zero);
    controller.syncUser('casey', 1, savedFilmIds: {});
    expect(controller.items, isEmpty);
    service.reads.first.complete([alien]);
    await Future<void>.delayed(Duration.zero);
    expect(controller.items, isEmpty);
    service.reads.last.complete([]);
    await Future<void>.delayed(Duration.zero);
    expect(await store.read('local', 'casey'), isEmpty);
  });

  test('removed membership stays removed before a failed refresh can finish',
      () async {
    await store.write('local', 'casey', [alien], isCurrent: () => true);
    final service = HeldSoon();
    final controller = WatchSoonController(service: service, scope: 'local')
      ..syncUser('casey', 0, savedFilmIds: {alien.id});
    addTearDown(controller.dispose);
    await Future<void>.delayed(Duration.zero);
    controller.syncUser('casey', 1, savedFilmIds: {});
    await Future<void>.delayed(Duration.zero);
    expect(controller.items, isEmpty);
    // The persisted removal must not depend on any subsequent network response.
    expect(await store.read('local', 'casey'), isEmpty);
    service.reads.first.completeError(StateError('Old offline request'));
    await Future<void>.delayed(Duration.zero);
    service.reads.last.completeError(StateError('Refresh offline too'));
    await Future<void>.delayed(Duration.zero);
    expect(await store.read('local', 'casey'), isEmpty);
  });

  test('account switch clears private copy and rejects both late reads',
      () async {
    await store.write('local', 'casey', [alien], isCurrent: () => true);
    final service = HeldSoon(), cache = HeldStore();
    final controller =
        WatchSoonController(service: service, store: cache, scope: 'local')
          ..syncUser('casey', 0);
    addTearDown(controller.dispose);
    await Future<void>.delayed(Duration.zero);
    controller.syncUser('robin', 0);
    expect(controller.items, isEmpty);
    await Future<void>.delayed(Duration.zero);
    cache.gate.complete([alien]);
    service.reads.first.complete([alien]);
    service.reads.last.complete([]);
    await Future<void>.delayed(Duration.zero);
    expect(controller.items, isEmpty);
    expect(await store.read('local', 'casey'), isNull);
    controller.syncUser(null, 0);
    await Future<void>.delayed(Duration.zero);
    expect(await store.read('local', 'robin'), isNull);
  });

  test('permission denial clears the card and cannot restore it from disk',
      () async {
    await store.write('local', 'casey', [alien], isCurrent: () => true);
    final service = HeldSoon();
    final controller = WatchSoonController(service: service, scope: 'local')
      ..syncUser('casey', 0);
    addTearDown(controller.dispose);
    await Future<void>.delayed(Duration.zero);
    expect(controller.items, isNotEmpty);
    service.reads.single
        .completeError(const ApiException(statusCode: 403, message: 'Denied'));
    await Future<void>.delayed(Duration.zero);
    expect(controller.items, isEmpty);
    expect(await store.read('local', 'casey'), isNull);
  });

  test('failed priority changes preserve the last successful copy', () async {
    await store.write('local', 'casey', [alien], isCurrent: () => true);
    final service = HeldSoon()..failWrites = true;
    final controller = WatchSoonController(service: service, scope: 'local')
      ..syncUser('casey', 0);
    addTearDown(controller.dispose);
    await Future<void>.delayed(Duration.zero);
    expect(await controller.set(alien, false), false);
    expect(controller.items.single.id, alien.id);
    expect((await store.read('local', 'casey'))!.single.id, alien.id);
    service.reads.first.complete([alien]);
    await Future<void>.delayed(Duration.zero);
    for (final read in service.reads.where((read) => !read.isCompleted)) {
      read.complete([alien]);
    }
    await Future<void>.delayed(Duration.zero);
  });
}
