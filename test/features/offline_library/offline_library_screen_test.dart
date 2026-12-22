import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/offline_library/data/offline_library_store.dart';
import 'package:flixie_app/features/offline_library/models/offline_library_snapshot.dart';
import 'package:flixie_app/features/offline_library/presentation/controllers/offline_library_controller.dart';
import 'package:flixie_app/features/offline_library/presentation/offline_library_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'support/offline_library_fixture.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/offline_library_journey.dart';

class _MemoryStore extends OfflineLibraryStore {
  final saved = <OfflineLibrarySnapshot>[];
  @override
  Future<OfflineLibrarySnapshot?> read(String scope, String identity) async =>
      saved.lastOrNull;
  @override
  Future<void> write(OfflineLibrarySnapshot snapshot,
      {required bool Function() isCurrent}) async {
    if (isCurrent()) saved.add(snapshot);
  }
}

void main() {
  testWidgets(
      'Update saved copy shows the watchlist and diary after one mixed batch',
      (tester) async {
    final auth = OfflineFixtureAuth();
    final service = OfflineFixtureService();
    final store = _MemoryStore();
    final controller = OfflineLibraryController(
        currentIdentity: () => 'fixture',
        service: service,
        store: store,
        posters: OfflineFixturePosters(),
        debounce: const Duration(days: 1))
      ..sync(auth);
    addTearDown(auth.dispose);
    addTearDown(controller.dispose);
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: controller,
        child: MaterialApp(
            theme: AppTheme.darkTheme, home: const OfflineLibraryScreen())));
    await tester.pumpAndSettle();
    final update = find.text('Update saved copy');
    await tester.ensureVisible(update);
    await tester.pumpAndSettle();
    await tester.tap(update);
    await tester.pumpAndSettle();
    expect(find.text('Watchlist (4)'), findsOneWidget);
    expect(find.text('Film diary (1)'), findsOneWidget);
    expect(service.providerPageSizes, [4]);
    expect(store.saved, hasLength(2));
    expect(store.saved.last.availability, hasLength(4));
    await tester.pumpWidget(const SizedBox.shrink());
    controller.didChangeAppLifecycleState(AppLifecycleState.paused);
  });

  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(834, 1194)
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'offline restart browse and account clearing at $size / $scale',
          (t) => runOfflineLibraryJourney(t, size: size, scale: scale));
    }
  }
}
