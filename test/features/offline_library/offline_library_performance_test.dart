import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/offline_library/presentation/controllers/offline_library_controller.dart';
import 'support/offline_library_fixture.dart';
import 'support/large_offline_library.dart';

void main() {
  // A real frame clock and a real temporary file, with synthetic network reads.
  // Log timings for comparison only. Enforce deterministic work budgets.
  WidgetsFlutterBinding.ensureInitialized();
  test(
      '300 saved titles and 500 diary entries use two saves and skip unchanged resumes',
      () async {
    final directory = await Directory.systemTemp.createTemp('offline-fixture-');
    final auth = OfflineFixtureAuth(user: largeOfflineLibrary());
    final service = OfflineFixtureService()..entries = largeOfflineDiary();
    final store = CountingOfflineStore(directory);
    final controller = OfflineLibraryController(
        currentIdentity: () => 'owner',
        store: store,
        service: service,
        posters: OfflineFixturePosters(),
        debounce: const Duration(milliseconds: 70));
    runApp(const MaterialApp(home: Center(child: CircularProgressIndicator())));
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final frames = <FrameTiming>[];
    final ticks = <int>[];
    final time = Stopwatch()..start();
    int last = 0;
    void collect(List<FrameTiming> batch) => frames.addAll(batch);
    SchedulerBinding.instance.addTimingsCallback(collect);
    final tick = Ticker((_) {
      final now = time.elapsedMicroseconds;
      if (last > 0) ticks.add(now - last);
      last = now;
    })
      ..start();
    Future<void> measure(String name, Future<void> Function() run) async {
      frames.clear();
      ticks.clear();
      final count = store.writes;
      final start = time.elapsedMilliseconds;
      await run();
      final ms = time.elapsedMilliseconds - start;
      await Future<void>.delayed(const Duration(milliseconds: 180));
      final ui = frames.map((f) => f.buildDuration.inMicroseconds).toList()
        ..sort();
      ticks.sort();
      String stats(List<int> a) => a.isEmpty
          ? 'empty'
          : '${a.length} p95=${a[(a.length - 1) * 95 ~/ 100]} max=${a.last}';
      debugPrint(
          'OFFLINE_LIBRARY $name ms=$ms writes=${store.writes - count} providerBatches=${service.providerPageSizes.length} frameUs=${stats(ui)} tickUs=${stats(ticks)}');
    }

    try {
      controller.sync(auth);
      await measure('manual', () => controller.refresh());
      expect(controller.snapshot!.diary.length, 500);
      expect(controller.snapshot!.titles.length, 300);
      expect(service.providerPageSizes, List.filled(12, 25));
      expect(service.providerReads.toSet(), hasLength(300));
      expect(service.maxActiveProviders, 1);
      expect(controller.snapshot!.availability, hasLength(300));
      expect(store.writes, lessThanOrEqualTo(2));
      final writes = store.writes;
      final before = controller.snapshot;
      await measure('resume', () async {
        controller.didChangeAppLifecycleState(AppLifecycleState.paused);
        controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
        await Future<void>.delayed(const Duration(milliseconds: 300));
        await store.read('unused', 'queue-drain');
      });
      expect(store.writes, writes);
      expect(controller.snapshot, same(before));
      expect(service.diaryReads, 1);
      expect(service.providerPageSizes, hasLength(12));
      final restored = await store.read(controller.scope, 'owner');
      expect(restored!.diary, hasLength(500));
      expect(restored.availability, hasLength(300));
    } finally {
      SchedulerBinding.instance.removeTimingsCallback(collect);
      tick.dispose();
      controller.dispose();
      auth.dispose();
      await directory.delete(recursive: true);
    }
  });
}
