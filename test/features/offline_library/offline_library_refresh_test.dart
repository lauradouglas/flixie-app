import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/offline_library/data/offline_library_data_service.dart';
import 'package:flixie_app/features/offline_library/presentation/controllers/offline_library_controller.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/large_offline_library.dart';
import 'support/offline_library_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late CountingOfflineStore store;
  late OfflineFixtureAuth auth;
  late OfflineLibraryController controller;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('offline-refresh-');
    store = CountingOfflineStore(directory);
    auth = OfflineFixtureAuth();
  });

  void start(OfflineLibraryDataService service, {bool automatic = false}) {
    controller = OfflineLibraryController(
        currentIdentity: () => 'local-owner',
        scope: 'test',
        posters: OfflineFixturePosters(),
        store: store,
        service: service,
        debounce: automatic ? Duration.zero : const Duration(days: 1))
      ..sync(auth);
  }

  tearDown(() async {
    controller.dispose();
    auth.dispose();
    await store.read('test', 'queue-drain');
    await directory.delete(recursive: true);
  });

  test(
      'HTTP batches keep movie and show IDs distinct and retain unknown offers',
      () async {
    auth.cachedWatchProvidersByMovieId = {
      129: [offlineOffer()]
    };
    start(const OfflineLibraryDataService());
    final posts = <http.Request>[];
    http.Response ok(Object value) => http.Response(jsonEncode(value), 200,
        headers: {'content-type': 'application/json'});
    const empty = {'stream': [], 'rent': [], 'buy': []};
    await http.runWithClient(
        () => controller.refresh(),
        () => MockClient((request) async {
              if (request.url.path.endsWith('/movie/watches')) return ok([]);
              if (request.url.path.endsWith('/watch-providers')) {
                return ok({'watchProviders': []});
              }
              posts.add(request);
              return ok({
                'region': 'GB',
                'items': [
                  {
                    'mediaType': 'show',
                    'id': 348,
                    'providers': {
                      ...empty,
                      'rent': [
                        {'id': 8, 'providerName': 'Netflix'}
                      ]
                    }
                  },
                  {'mediaType': 'movie', 'id': 348, 'providers': empty},
                  {'mediaType': 'movie', 'id': 129, 'providers': null},
                ]
              });
            }));
    expect(posts.single.method, 'POST');
    expect(posts.single.url.path, '/media/watch-providers/batch');
    expect(jsonDecode(posts.single.body), {
      'region': 'GB',
      'titles': [
        for (final id in [348, 129, 634649]) {'mediaType': 'movie', 'id': id},
        {'mediaType': 'show', 'id': 348},
      ]
    });
    final saved = (await store.read('test', 'local-owner'))!;
    expect(saved.availability['movie:348']!.offers, isEmpty);
    expect(saved.availability['show:348']!.offers.single.isRental, isTrue);
    expect(
        saved.availability['movie:129']!.offers.single.isIncludedOffer, isTrue);
    expect(saved.availability.containsKey('movie:634649'), isFalse);
    expect(controller.notice, isNotNull);
    expect(store.writes, 2);
  });

  for (final background in [false, true]) {
    test(
        'completed pages survive ${background ? 'backgrounding' : 'a failed batch'}',
        () async {
      auth.account = largeOfflineLibrary();
      final service = OfflineFixtureService();
      start(service);
      controller.addListener(() {
        if (controller.providersDone == 25) {
          if (background) {
            controller.didChangeAppLifecycleState(AppLifecycleState.paused);
          } else {
            service.failProviders = true;
          }
        }
      });
      await controller.refresh();
      final saved = (await store.read('test', 'local-owner'))!;
      expect(saved.availability, hasLength(25));
      expect(saved.diary.single.notes, offlineDiaryEntry.notes);
      expect(service.providerPageSizes, background ? [25] : [25, 25]);
      if (!background) expect(controller.notice, isNotNull);
      expect(store.writes, 2);
    });
  }

  test('late GB results cannot overwrite a US library', () async {
    final service = OfflineFixtureService()..providerGate = Completer<void>();
    start(service);
    final updating = controller.refresh();
    while (service.activeProviders == 0) {
      await Future<void>.delayed(Duration.zero);
    }
    auth.account = offlineCasey(region: 'US');
    controller.sync(auth);
    service.providerGate!.complete();
    await updating;
    expect(controller.snapshot!.availability, isEmpty);
    await controller.refresh();
    final saved = (await store.read('test', 'local-owner'))!;
    expect(saved.region, 'US');
    expect(saved.availability.values.map((offer) => offer.region),
        everyElement('US'));
  });

  test('long resume saves a remote note edit but skips an identical diary',
      () async {
    final service = OfflineFixtureService();
    start(service, automatic: true);
    await controller.refresh();
    final writes = store.writes;
    final previous = controller.snapshot;
    Future<void> recover() async {
      final finished = Completer<void>();
      void observe() {
        if (!controller.syncing && !finished.isCompleted) finished.complete();
      }

      controller.addListener(observe);
      controller.didChangeAppLifecycleState(AppLifecycleState.paused);
      auth.account = offlineCasey();
      auth.activityVersion++;
      auth.activityIncludesRefreshedProfile = true;
      controller.sync(auth);
      controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await finished.future.timeout(const Duration(seconds: 10));
      controller.removeListener(observe);
    }

    service.entries = [MovieWatchEntry.fromJson(offlineDiaryEntry.toJson())];
    await recover();
    expect(store.writes, writes);
    expect(controller.snapshot, same(previous));
    service.entries = [
      MovieWatchEntry.fromJson({
        ...offlineDiaryEntry.toJson(),
        'notes': 'Changed on another device',
      })
    ];
    await recover();
    expect(store.writes, writes + 1);
    final saved = await store.read('test', 'local-owner');
    expect(saved!.diary.single.notes, 'Changed on another device');
  });

  test(
      'equivalent profile and service edits skip diary reads until a diary change',
      () async {
    final service = OfflineFixtureService();
    start(service, automatic: true);
    Future<void> automaticUpdate() {
      final done = Completer<void>();
      void finish() {
        if (!controller.syncing && !controller.restoring && !done.isCompleted) {
          done.complete();
        }
      }

      controller.addListener(finish);
      controller.sync(auth);
      return done.future
          .timeout(const Duration(seconds: 5))
          .whenComplete(() => controller.removeListener(finish));
    }

    await controller.refresh();
    final initial = store.writes;
    auth.account = offlineCasey();
    await automaticUpdate();
    expect(store.writes, initial);
    auth.cachedUserWatchProviderIds = {4, 8};
    auth.cachedWatchProvidersByShowId = {
      348: [offlineOffer()]
    };
    await automaticUpdate();
    expect(store.writes, initial + 1);
    expect(controller.snapshot!.selectedProviderIds, {4, 8});
    expect(
        controller
            .snapshot!.availability['show:348']!.offers.single.isIncludedOffer,
        isTrue);
    auth.account = auth.account!.copyWith(movieWatchlist: []);
    auth.markChanged(ActivityArea.watchlist);
    await automaticUpdate();
    expect(controller.snapshot!.titles.single.isShow, isTrue);
    expect(service.diaryReads, 1);
    service.entries = [];
    auth.markChanged(ActivityArea.diary);
    await automaticUpdate();
    expect(service.diaryReads, 2);
    expect(controller.snapshot!.diary, isEmpty);
  });
}
