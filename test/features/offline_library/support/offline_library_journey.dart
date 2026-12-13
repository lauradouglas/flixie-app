import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/offline_library/data/offline_library_store.dart';
import 'package:flixie_app/features/offline_library/presentation/controllers/offline_library_controller.dart';
import 'package:flixie_app/features/offline_library/presentation/offline_library_screen.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'offline_library_fixture.dart';

Future<void> runOfflineLibraryJourney(WidgetTester t,
    {Size? size, double scale = 1}) async {
  if (size != null) {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
  }
  String? identity = 'fictional-device-owner';
  final auth = OfflineFixtureAuth(),
      service = OfflineFixtureService(),
      posters = OfflineFixturePosters();
  late Directory directory;
  late OfflineLibraryController controller;
  await t.runAsync(() async {
    directory =
        await Directory.systemTemp.createTemp('flixie-offline-native-fixture-');
    final store = OfflineLibraryStore(directory: () async => directory);
    var first = OfflineLibraryController(
        currentIdentity: () => identity,
        store: store,
        service: service,
        posters: posters,
        scope: 'isolated-fixture',
        debounce: const Duration(days: 1));
    first.sync(auth);
    await first.refresh();
    first.dispose();
    // New process-equivalent state: no loaded backend profile, no working network.
    auth.account = null;
    auth.status = AuthStatus.unknown;
    service.failDiary = true;
    service.failProviders = true;
    controller = OfflineLibraryController(
        currentIdentity: () => identity,
        store: OfflineLibraryStore(directory: () async => directory),
        service: service,
        posters: posters,
        scope: 'isolated-fixture',
        debounce: const Duration(days: 1));
    controller.sync(auth);
    await controller.store.read('isolated-fixture', 'queue-drain');
    await Future<void>.delayed(Duration.zero);
  });
  addTearDown(() async {
    controller.dispose();
    auth.dispose();
    await t.runAsync(() async => directory.delete(recursive: true));
  });
  expect(controller.snapshot, isNotNull);
  final reads = service.diaryReads;
  await t.pumpWidget(ChangeNotifierProvider.value(
      value: controller,
      child: MaterialApp(
          theme: AppTheme.darkTheme,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: const OfflineLibraryScreen())));
  await t.pumpAndSettle();
  final libraryScroll = find
      .descendant(
          of: find.byType(CustomScrollView), matching: find.byType(Scrollable))
      .first;
  await t.scrollUntilVisible(find.text('Alien'), 250,
      scrollable: libraryScroll, maxScrolls: 30);
  expect(find.text('Alien'), findsOneWidget);
  expect(find.text('Netflix · Streaming'), findsWidgets);
  await t.scrollUntilVisible(find.text('Alien: Earth'), 250,
      scrollable: libraryScroll, maxScrolls: 30);
  expect(find.text('Alien: Earth'), findsOneWidget);
  expect(find.text('Update saved copy'), findsNothing);
  expect(find.text('Save'), findsNothing);
  expect(find.text('Log watch'), findsNothing);
  expect(service.diaryReads, reads);
  await t.scrollUntilVisible(find.text('Film diary (1)'), -300,
      scrollable: libraryScroll, maxScrolls: 30);
  await t.pumpAndSettle();
  await t.tap(find.text('Film diary (1)'));
  await t.pumpAndSettle();
  await t.scrollUntilVisible(find.text(offlineDiaryEntry.notes!), 250,
      scrollable: libraryScroll, maxScrolls: 30);
  expect(find.text('8.5'), findsOneWidget);
  expect(find.text('/10'), findsOneWidget);
  expect(find.text('Cinema'), findsOneWidget);
  expect(find.text('With Jamie & Alex'), findsOneWidget);
  // The compact card retains people in text; the local detail keeps every
  // companion and their own border, without making a profile/network request.
  // A large-text entry can be taller than the viewport. Scroll the actual
  // surface until the note can receive a touch, rather than tapping cached UI.
  final note = find.text(offlineDiaryEntry.notes!);
  for (var i = 0; i < 20 && note.hitTestable().evaluate().isEmpty; i++) {
    await t.drag(find.byKey(const ValueKey('offline-library-scroll')),
        const Offset(0, -100));
    await t.pumpAndSettle();
  }
  expect(note.hitTestable(), findsOneWidget);
  await t.tap(find.text(offlineDiaryEntry.notes!));
  await t.pumpAndSettle();
  expect(find.text('Your diary entry'), findsOneWidget);
  expect(find.text('Alex'), findsOneWidget);
  expect(find.text('Jamie'), findsOneWidget);
  expect(
      t.widget<ProfileAvatarView>(find.byType(ProfileAvatarView)).profileBadges,
      ['EARLY_ADOPTER']);
  expect(service.diaryReads, reads);
  await t.runAsync(() async {
    identity = 'different-owner';
    controller.sync(auth);
    expect(controller.snapshot, isNull);
    await controller.store.read('isolated-fixture', 'queue-drain');
  });
  await t.pumpAndSettle();
  expect(find.text('Alien'), findsNothing);
  expect(find.text(offlineDiaryEntry.notes!), findsNothing);
  expect(t.takeException(), isNull);
  // Drain the old account's queued clear before fixture cleanup.
  await t
      .runAsync(() => controller.store.read('isolated-fixture', 'queue-drain'));
}
