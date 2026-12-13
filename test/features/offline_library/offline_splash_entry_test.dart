import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/authentication/presentation/pages/splash_screen.dart';
import 'package:flixie_app/features/offline_library/data/offline_library_store.dart';
import 'package:flixie_app/features/offline_library/models/offline_library_snapshot.dart';
import 'package:flixie_app/features/offline_library/presentation/controllers/offline_library_controller.dart';
import 'support/offline_library_fixture.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(834, 1194)
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'recovery can open the saved copy without authenticating at $size / $scale',
          (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final auth = OfflineFixtureAuth()
          ..account = null
          ..status = AuthStatus.unknown
          ..recoveryError =
              'Couldn’t connect to Flixie. Check your connection and retry.';
        final service = OfflineFixtureService()..failDiary = true;
        late Directory directory;
        late OfflineLibraryController controller;
        await t.runAsync(() async {
          directory = await Directory.systemTemp
              .createTemp('flixie-offline-splash-fixture-');
          final store = OfflineLibraryStore(directory: () async => directory);
          await store.write(
              OfflineLibrarySnapshot(
                  identity: 'fictional-firebase',
                  scope: 'fixture',
                  userId: 'fictional-casey',
                  region: 'GB',
                  savedAt: DateTime.utc(2026, 11, 12),
                  titles: OfflineSavedTitle.fromUser(offlineCasey())),
              isCurrent: () => true);
          controller = OfflineLibraryController(
              currentIdentity: () => 'fictional-firebase',
              store: store,
              posters: OfflineFixturePosters(),
              service: service,
              scope: 'fixture',
              debounce: const Duration(days: 1));
          controller.sync(auth);
          await store.read('fixture', 'queue-drain');
        });
        addTearDown(() async {
          controller.dispose();
          auth.dispose();
          await t.runAsync(() => directory.delete(recursive: true));
        });
        await t.pumpWidget(MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider.value(value: controller)
            ],
            child: MaterialApp(
                theme: AppTheme.darkTheme,
                builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: TextScaler.linear(scale)),
                    child: child!),
                home: const SplashScreen())));
        await t.pumpAndSettle();
        final button = find.text('Browse saved library');
        await t.ensureVisible(button);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await t.tap(button);
        await t.pumpAndSettle();
        expect(find.textContaining('Available offline'), findsOneWidget);
        expect(find.textContaining('Copy from'), findsOneWidget);
        expect(auth.status, AuthStatus.unknown);
        expect(service.diaryReads, 0);
        expect(find.text('Update saved copy'), findsNothing);
        expect(t.takeException(), isNull);
      });
    }
  }
}
