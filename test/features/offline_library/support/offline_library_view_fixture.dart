import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/offline_library/data/offline_library_store.dart';
import 'package:flixie_app/features/offline_library/data/offline_poster_store.dart';
import 'package:flixie_app/features/offline_library/models/offline_library_snapshot.dart';
import 'package:flixie_app/features/offline_library/presentation/controllers/offline_library_controller.dart';
import 'package:flixie_app/features/offline_library/presentation/offline_library_screen.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'offline_library_fixture.dart';

OfflineLibrarySnapshot offlineViewSnapshot(
        {bool diarySaved = true,
        List<MovieWatchEntry>? entries,
        String region = 'GB'}) =>
    OfflineLibrarySnapshot(
        identity: 'fictional-offline-view',
        scope: 'isolated-fixture',
        userId: 'fictional-casey',
        region: region,
        savedAt: DateTime(2026, 11, 13),
        diarySavedAt: diarySaved ? DateTime(2026, 11, 12) : null,
        titles: const [
          OfflineSavedTitle(
              id: 348,
              title: 'Alien',
              genres: ['Horror', 'Science Fiction'],
              isShow: false,
              releaseDate: '1979-05-25'),
          OfflineSavedTitle(
              id: 634649,
              title: 'Spider-Man: No Way Home — a very long saved film title',
              genres: ['Action', 'Adventure'],
              isShow: false,
              releaseDate: '2021-12-15'),
          OfflineSavedTitle(
              id: 129,
              title: 'The Odyssey',
              genres: ['Action', 'Adventure', 'Fantasy'],
              isShow: false,
              releaseDate: '2026-07-17'),
          OfflineSavedTitle(
              id: 348,
              title: 'Alien: Earth',
              genres: ['Drama', 'Sci-Fi & Fantasy'],
              isShow: true,
              releaseDate: '2025-08-12'),
        ],
        diary: entries ?? [offlineDiaryEntry],
        selectedProviderIds: const {8, 9, 2},
        availability: {
          'movie:348': OfflineAvailability(
              region: 'GB',
              savedAt: DateTime(2026, 11, 13),
              offers: [
                WatchProvider.fromJson({
                  'id': 8,
                  'providerName': 'Netflix',
                  'availabilityType': 'flatrate'
                }),
                WatchProvider.fromJson({
                  'id': 9,
                  'providerName': 'Prime Video',
                  'availabilityType': 'flatrate'
                }),
                WatchProvider.fromJson({
                  'id': 2,
                  'providerName': 'Apple TV',
                  'availabilityTypes': ['rent', 'buy']
                }),
              ]),
          'movie:634649': OfflineAvailability(
              region: 'GB',
              savedAt: DateTime(2026, 11, 12),
              offers: [
                WatchProvider.fromJson({
                  'id': 7,
                  'providerName': 'A much longer saved provider name',
                  'availabilityTypes': ['free', 'ads', 'rent', 'buy']
                })
              ]),
          'show:348': OfflineAvailability(
              region: 'GB', savedAt: DateTime(2026, 11, 12), offers: const []),
        });

Future<OfflineLibraryController> pumpOfflineLibraryView(WidgetTester t,
    {OfflineLibrarySnapshot? snapshot,
    Size size = const Size(390, 844),
    double scale = 1,
    Brightness brightness = Brightness.dark,
    OfflinePosterStore? posters,
    GlobalKey? capture}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final auth = OfflineFixtureAuth()
    ..account = null
    ..status = AuthStatus.unknown;
  final service = OfflineFixtureService()
    ..failDiary = true
    ..failProviders = true;
  late Directory directory;
  late OfflineLibraryController controller;
  await t.runAsync(() async {
    directory = await Directory.systemTemp.createTemp('flixie-offline-view-');
    final store = OfflineLibraryStore(directory: () async => directory);
    await store.write(snapshot ?? offlineViewSnapshot(), isCurrent: () => true);
    controller = OfflineLibraryController(
        currentIdentity: () => 'fictional-offline-view',
        scope: 'isolated-fixture',
        store: store,
        posters: posters ?? OfflineFixturePosters(),
        service: service,
        debounce: const Duration(days: 1));
    controller.sync(auth);
    await store.read('isolated-fixture', 'queue-drain');
    await Future<void>.delayed(Duration.zero);
  });
  addTearDown(() async {
    controller.dispose();
    auth.dispose();
    await t.runAsync(() async => directory.delete(recursive: true));
  });
  await t.pumpWidget(RepaintBoundary(
      key: capture,
      child: ChangeNotifierProvider.value(
          value: controller,
          child: MaterialApp(
              theme: brightness == Brightness.dark
                  ? AppTheme.darkTheme
                  : AppTheme.lightTheme,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!),
              home: const OfflineLibraryScreen()))));
  await t.pumpAndSettle();
  expect(service.diaryReads, 0);
  expect(service.providerReads, isEmpty);
  return controller;
}

Future<void> touchOffline(WidgetTester t, Finder finder) async {
  for (var i = 0; i < 30 && finder.hitTestable().evaluate().isEmpty; i++) {
    await t.drag(find.byKey(const ValueKey('offline-library-scroll')),
        const Offset(0, -100));
    await t.pumpAndSettle();
  }
  expect(finder.hitTestable(), findsOneWidget);
  await t.tap(finder);
  await t.pumpAndSettle();
}
