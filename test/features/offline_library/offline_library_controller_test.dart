import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flixie_app/features/offline_library/data/offline_library_store.dart';
import 'package:flixie_app/features/offline_library/presentation/controllers/offline_library_controller.dart';
import 'support/offline_library_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late OfflineLibraryStore store;
  late OfflineFixtureAuth auth;
  late OfflineFixtureService service;
  late OfflineLibraryController controller;
  String? identity;
  setUp(() async {
    directory =
        await Directory.systemTemp.createTemp('flixie-offline-controller-');
    store = OfflineLibraryStore(directory: () async => directory);
    identity = 'fixture-firebase';
    auth = OfflineFixtureAuth();
    service = OfflineFixtureService();
    controller = OfflineLibraryController(
        currentIdentity: () => identity,
        store: store,
        service: service,
        posters: OfflineFixturePosters(),
        scope: 'fixture-environment',
        debounce: const Duration(days: 1));
    controller.sync(auth);
  });
  tearDown(() async {
    controller.dispose();
    auth.dispose();
    await store.read('fixture-environment', 'queue-drain');
    await directory.delete(recursive: true);
  });
  test(
      'saves all titles and diary, keeps movie/show IDs separate and limits provider concurrency',
      () async {
    await controller.refresh();
    final saved = controller.snapshot!;
    expect(saved.titles.length, 4);
    expect(saved.diary.single.rating, 8.5);
    expect(
        saved.availability['movie:348']!.offers.single.isIncludedOffer, true);
    expect(saved.availability['show:348']!.offers.single.isRental, true);
    expect(saved.availability['movie:129']!.offers, isEmpty);
    expect(service.maxActiveProviders, lessThanOrEqualTo(4));
    expect(saved.selectedProviderIds, {8});
    final restored =
        await store.read('fixture-environment', 'fixture-firebase');
    expect(restored!.titles.firstWhere((t) => t.key == 'movie:348').genres,
        ['Horror', 'Science Fiction']);
    expect(restored.titles.firstWhere((t) => t.key == 'show:348').genres,
        ['Drama']);
    expect(
        (await store.read('fixture-environment', 'fixture-firebase'))!
            .diary
            .length,
        1);
  });
  test(
      'automatic preparation saves the whole library but bounds provider reads to twenty',
      () async {
    controller.dispose();
    auth.account = offlineCasey().copyWith(showWatchlist: [], movieWatchlist: [
      for (var i = 0; i < 40; i++)
        WatchlistMovie(
            id: 'fixture-$i',
            userId: 'fictional-casey',
            movieId: 1000 + i,
            movie:
                WatchlistMovieDetails(id: 1000 + i, title: 'Fixture film $i')),
    ]);
    controller = OfflineLibraryController(
        currentIdentity: () => identity,
        store: store,
        service: service,
        posters: OfflineFixturePosters(),
        scope: 'fixture-environment',
        debounce: Duration.zero);
    final complete = Completer<void>();
    controller.addListener(() {
      if (!controller.syncing &&
          service.providerReads.length == 20 &&
          controller.snapshot?.diarySavedAt != null &&
          !complete.isCompleted) {
        complete.complete();
      }
    });
    controller.sync(auth);
    await complete.future.timeout(const Duration(seconds: 10));
    expect(controller.snapshot!.titles.length, 40);
    expect(controller.snapshot!.availability.length, 20);
    expect(service.maxActiveProviders, lessThanOrEqualTo(4));
  });
  test('failed reads preserve cached diary and provider evidence', () async {
    await controller.refresh();
    final date = controller.snapshot!.diarySavedAt;
    service.failDiary = true;
    service.failProviders = true;
    await controller.refresh();
    expect(controller.snapshot!.diary.single.notes, offlineDiaryEntry.notes);
    expect(controller.snapshot!.diarySavedAt, date);
    expect(
        controller
            .snapshot!.availability['movie:348']!.offers.single.providerName,
        'Netflix');
    expect(controller.notice, isNotNull);
    expect(controller.syncing, false);
  });
  test(
      'account changes hide the copy immediately and reject late diary responses',
      () async {
    await controller.refresh();
    service.diaryGate = Completer<void>();
    final updating = controller.refresh();
    while (service.diaryReads < 2) {
      await Future<void>.delayed(Duration.zero);
    }
    identity = 'other-firebase';
    expect(controller.snapshot, isNull);
    auth.account = offlineCasey(id: 'other-casey');
    controller.sync(auth);
    service.diaryGate!.complete();
    await updating;
    expect(controller.snapshot?.diary ?? [], isEmpty);
    expect(await store.read('fixture-environment', 'fixture-firebase'), isNull);
  });
  test(
      'sign-out clears private files without granting an offline authenticated session',
      () async {
    await controller.refresh();
    auth.status = AuthStatus.unauthenticated;
    controller.sync(auth);
    expect(controller.snapshot, isNull);
    expect(controller.canRefresh, false);
    expect(await store.read('fixture-environment', 'fixture-firebase'), isNull);
    expect(auth.status, AuthStatus.unauthenticated);
  });
  test('cached providers from a different country are never relabelled',
      () async {
    auth.cachedWatchProviderRegion = 'US';
    auth.cachedWatchProvidersByMovieId = {
      348: [offlineOffer()]
    };
    await controller.refresh(includeProviders: false);
    expect(controller.snapshot!.region, 'GB');
    expect(controller.snapshot!.availability, isEmpty);
  });
  test('clear is not undone by in-flight work and can be refreshed explicitly',
      () async {
    await controller.refresh();
    service.providerGate = Completer<void>();
    final updating = controller.refresh();
    while (service.activeProviders == 0) {
      await Future<void>.delayed(Duration.zero);
    }
    await controller.clear();
    service.providerGate!.complete();
    await updating;
    expect(controller.snapshot, isNull);
    expect(await store.read('fixture-environment', 'fixture-firebase'), isNull);
    service.providerGate = null;
    await controller.refresh();
    expect(controller.snapshot!.titles.length, 4);
  });
}
