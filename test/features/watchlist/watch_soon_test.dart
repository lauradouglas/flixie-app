import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flixie_app/features/watchlist/data/watch_soon_service.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watch_soon_button.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watch_soon_section.dart';

const alien =
    WatchlistMovieDetails(id: 348, title: 'Alien', releaseDate: '1979-05-25');

class FakeSoon extends WatchSoonService {
  List<WatchlistMovieDetails> rows = [];
  bool fail = false;
  int writes = 0;
  Completer<List<WatchlistMovieDetails>>? readGate;
  Completer<void>? writeGate;
  @override
  Future<List<WatchlistMovieDetails>> load() async =>
      readGate == null ? [...rows] : await readGate!.future;
  @override
  Future<void> set(int id, bool enabled) async {
    writes++;
    await writeGate?.future;
    if (fail) throw StateError('offline');
    rows = enabled ? [alien] : [];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final home in [true, false]) {
    testWidgets('poster opens film details without changing Watch soon ($home)',
        (tester) async {
      const film = WatchlistMovieDetails(
          id: 348,
          title: 'Alien',
          posterPath: '/fictional-alien.jpg',
          releaseDate: '1979-05-25');
      final service = FakeSoon()..rows = [film];
      final controller = WatchSoonController(service: service)
        ..syncUser('viewer', 0);
      addTearDown(controller.dispose);
      var logs = 0;
      GoRouterState? opened;
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (_, __) => Scaffold(
                body: WatchSoonSection(home: home, onLog: (_) => logs++))),
        GoRoute(
            path: '/movies/:id',
            builder: (_, state) {
              opened = state;
              return const Scaffold(body: Text('Film details'));
            }),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(ChangeNotifierProvider.value(
          value: controller,
          child: MaterialApp.router(
              theme: AppTheme.darkTheme, routerConfig: router)));
      await tester.pumpAndSettle();

      final poster = find.byKey(const ValueKey('watch-soon-poster-348'));
      expect(tester.getSize(poster),
          home ? const Size(88, 132) : const Size(48, 72));
      final semantics = tester.ensureSemantics();
      try {
        expect(
            tester.getSemantics(poster),
            matchesSemantics(
                label: 'View Alien',
                isButton: true,
                hasTapAction: true,
                hasFocusAction: true,
                isFocusable: true));
      } finally {
        semantics.dispose();
      }
      await tester.tap(poster);
      await tester.pumpAndSettle();
      expect(find.text('Film details'), findsOneWidget);
      expect(opened!.pathParameters['id'], '348');
      expect(opened!.uri.queryParameters['source'], 'watchlist');
      expect(
          opened!.extra, {'title': 'Alien', 'poster': '/fictional-alien.jpg'});
      expect(controller.contains(348), isTrue);
      expect(service.writes, 0);
      expect(logs, 0);

      router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text(home ? 'Log film' : 'Log watch'));
      expect(logs, 1);
      expect(service.writes, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
  test(
      'a pending initial priority read cannot restore a successfully logged film',
      () async {
    final service = FakeSoon()..readGate = Completer();
    final controller = WatchSoonController(service: service)
      ..syncUser('viewer', 0);
    final pending = service.readGate!;
    final read = controller.refresh();
    controller.watchLogged(348);
    service.readGate = null;
    pending.complete([alien]);
    await read;
    await Future<void>.delayed(Duration.zero);
    expect(controller.items, isEmpty);
    controller.dispose();
  });
  test('a stale refresh cannot erase a newly saved priority', () async {
    final service = FakeSoon()..readGate = Completer();
    final controller = WatchSoonController(service: service)
      ..syncUser('viewer', 0);
    await Future<void>.delayed(Duration.zero);
    final refresh = controller.refresh();
    expect(await controller.set(alien, true), isTrue);
    final pending = service.readGate!;
    service.readGate = null;
    pending.complete([]);
    await refresh;
    await Future<void>.delayed(Duration.zero);
    expect(controller.contains(348), isTrue);
    controller.dispose();
  });
  test(
      'old account reads and writes cannot expose priorities to the next account',
      () async {
    final service = FakeSoon()..readGate = Completer();
    final controller = WatchSoonController(service: service)
      ..syncUser('first', 0);
    await Future<void>.delayed(Duration.zero);
    final read = controller.refresh();
    final firstAccountRead = service.readGate!;
    controller.syncUser('second', 0);
    // Account readiness now begins an independent read for the next viewer.
    // Keep that response separate from the obsolete first-account response.
    final secondAccountRead = Completer<List<WatchlistMovieDetails>>();
    service.readGate = secondAccountRead;
    firstAccountRead.complete([alien]);
    await read;
    await Future<void>.delayed(Duration.zero);
    expect(controller.items, isEmpty);
    secondAccountRead.complete([]);
    await Future<void>.delayed(Duration.zero);
    service.readGate = null;
    service.writeGate = Completer();
    final write = controller.set(alien, true);
    controller.syncUser(null, 0);
    service.writeGate!.complete();
    expect(await write, isFalse);
    expect(controller.items, isEmpty);
    controller.dispose();
  });
  test('failed saves preserve saved choice and repeated taps issue one write',
      () async {
    final service = FakeSoon()..rows = [alien];
    final controller = WatchSoonController(service: service)
      ..syncUser('viewer', 0);
    await controller.refresh();
    service.fail = true;
    service.writeGate = Completer();
    final first = controller.set(alien, false);
    expect(await controller.set(alien, false), isFalse);
    service.writeGate!.complete();
    expect(await first, isFalse);
    expect(controller.contains(348), isTrue);
    expect(service.writes, 1);
    controller.dispose();
  });
  for (final spec in [
    (320.0, 1.0),
    (430.0, 1.0),
    (820.0, 1.0),
    (932.0, 1.0),
    (320.0, 2.0)
  ]) {
    testWidgets(
        'save is shared by Watchlist and Home; remove preserves watchlist at ${spec.$1}/${spec.$2}',
        (tester) async {
      tester.view.physicalSize = Size(spec.$1, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = FakeSoon();
      final controller = WatchSoonController(service: service)
        ..syncUser('viewer', 0);
      var logs = 0;
      await tester.pumpWidget(ChangeNotifierProvider.value(
          value: controller,
          child: MaterialApp(
              theme: AppTheme.darkTheme,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(spec.$2)),
                  child: child!),
              home: Scaffold(
                  body: SingleChildScrollView(
                      child: Column(children: [
                const WatchSoonButton(movie: alien),
                WatchSoonSection(onLog: (_) => logs++),
                const WatchSoonSection(home: true),
              ]))))));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('watch-soon-card-348')), findsNothing);
      await tester.tap(find.text('Watch soon'));
      await tester.pumpAndSettle();
      expect(
          find.byKey(const ValueKey('watch-soon-card-348')), findsNWidgets(2));
      expect(find.text('Alien'), findsNWidgets(2));
      await tester.ensureVisible(find.text('Log watch'));
      await tester.tap(find.text('Log watch'));
      expect(logs, 1);
      await tester
          .ensureVisible(find.byTooltip('Remove Alien from Watch soon').first);
      await tester.tap(find.byTooltip('Remove Alien from Watch soon').first);
      await tester.pumpAndSettle();
      expect(controller.items, isEmpty);
      expect(find.byKey(const ValueKey('watch-soon-card-348')), findsNothing);
      expect(find.text('Watch soon'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    });
  }
}
