import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/core/widgets/startup_projection.dart';
import 'package:flixie_app/core/widgets/startup_loading_dots.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_startup_gate.dart';

void main() {
  testWidgets('loading dots cover Home until its data and artwork are prepared',
      (t) async {
    final ready = Completer<bool>();
    var taps = 0;
    await t.pumpWidget(MaterialApp(
        home: StartupProjectionGate(
            child: Scaffold(
                body: TextButton(
                    onPressed: () => taps++,
                    child: const Text('Open Home'))))));
    StartupProjectionScope.maybeOf(t.element(find.text('Open Home')))!
        .onHomePreparation!(ready.future);
    await t.pump();
    await t.pump(const Duration(seconds: 2));
    await t.pump();
    expect(find.byType(StartupLoadingDots), findsOneWidget);
    expect(find.text('Open Home').hitTestable(), findsNothing);
    ready.complete(true);
    await t.pump();
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 180));
    await t.pump();
    expect(find.byType(StartupProjectionFrame), findsNothing);
    await t.tap(find.text('Open Home'));
    expect(taps, 1);
  });

  testWidgets('a held Home request releases after the four-second budget',
      (t) async {
    final ready = Completer<bool>();
    await t.pumpWidget(const MaterialApp(
        home: StartupProjectionGate(child: Scaffold(body: Text('Home')))));
    StartupProjectionScope.maybeOf(t.element(find.text('Home')))!
        .onHomePreparation!(ready.future);
    await t.pump();
    await t.pump(const Duration(seconds: 2));
    await t.pump();
    expect(find.byType(StartupProjectionFrame), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    await t.pump();
    await t.pump(const Duration(milliseconds: 180));
    expect(find.byType(StartupProjectionFrame), findsNothing);
    ready.complete(true);
    await t.pump();
    expect(find.byType(StartupProjectionFrame), findsNothing);
  });

  testWidgets('Reduce Motion keeps loading feedback still until Home is ready',
      (t) async {
    final ready = Completer<bool>();
    final router = GoRouter(routes: [
      GoRoute(
          path: '/', builder: (_, __) => const Scaffold(body: Text('Home'))),
    ]);
    await t.pumpWidget(MaterialApp.router(
        routerConfig: router,
        builder: (_, child) => MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: StartupProjectionGate(router: router, child: child!))));
    await t.pump();
    StartupProjectionScope.maybeOf(t.element(find.text('Home')))!
        .onHomePreparation!(ready.future);
    await t.pump();
    expect(find.byType(StartupLoadingDots), findsOneWidget);
    final dots = t
        .widgetList<Opacity>(find.descendant(
            of: find.byType(StartupLoadingDots),
            matching: find.byType(Opacity)))
        .map((w) => w.opacity)
        .toList();
    await t.pump(const Duration(milliseconds: 300));
    expect(
        t
            .widgetList<Opacity>(find.descendant(
                of: find.byType(StartupLoadingDots),
                matching: find.byType(Opacity)))
            .map((w) => w.opacity)
            .toList(),
        dots);
    ready.complete(true);
    await t.pump();
    await t.pump();
    expect(find.byType(StartupProjectionFrame), findsNothing);
    expect(find.text('Home').hitTestable(), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    router.dispose();
  });

  for (final size in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(844, 390),
    const Size(834, 1194)
  ]) {
    for (final reduced in [false, true]) {
      testWidgets(
          'one intro reveals a mounted usable destination: $size / $reduced',
          (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        var taps = 0, homeReveals = 0, homeCompletes = 0;
        Widget app() => MaterialApp(
                home: MediaQuery(
              data: MediaQueryData(
                  size: size,
                  disableAnimations: reduced,
                  textScaler: const TextScaler.linear(2)),
              child: StartupProjectionGate(
                  child: HomeStartupGate(
                onRevealed: () => homeReveals++,
                onCompleted: () => homeCompletes++,
                child: Scaffold(
                    body: Center(
                        child: TextButton(
                            onPressed: () => taps++,
                            child: const Text('Open Alien')))),
              )),
            ));
        await t.pumpWidget(app());
        await t.pump();
        expect(homeReveals, 1);
        expect(homeCompletes, 1);
        if (!reduced) {
          expect(find.byType(StartupProjectionFrame), findsOneWidget);
          final first =
              t.getRect(find.byKey(const ValueKey('startup-projection-icon')));
          expect(first.size, const Size(88, 88));
          expect(first.center, Offset(size.width / 2, size.height / 2 - 45));
          expect(find.text('Open Alien').hitTestable(), findsNothing);
          await t.pump(const Duration(milliseconds: 400));
          expect(
              t
                  .getSize(
                      find.byKey(const ValueKey('startup-projection-icon')))
                  .width,
              inExclusiveRange(88, 170));
          await t.pump(const Duration(milliseconds: 1600));
          await t.pump(); // Start the exit controller's first tick.
          await t.pump(const Duration(milliseconds: 180));
          await t.pumpAndSettle(const Duration(milliseconds: 20),
              EnginePhase.sendSemanticsUpdate, const Duration(seconds: 4));
        }
        expect(find.byType(StartupProjectionFrame), findsNothing);
        await t.tap(find.text('Open Alien'));
        expect(taps, 1);
        await t.pumpWidget(app());
        await t.pump(const Duration(seconds: 3));
        expect(find.byType(StartupProjectionFrame), findsNothing);
        expect(homeCompletes, 1);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('recovery immediately exposes Retry and never replays',
      (t) async {
    var taps = 0;
    Widget app(bool recovery) => MaterialApp(
            home: StartupProjectionGate(
          interrupt: recovery,
          child: Scaffold(
              body: TextButton(
                  onPressed: () => taps++, child: const Text('Retry'))),
        ));
    await t.pumpWidget(app(false));
    await t.pump(const Duration(milliseconds: 300));
    await t.pumpWidget(app(true));
    expect(find.byType(StartupProjectionFrame), findsNothing);
    await t.tap(find.text('Retry'));
    expect(taps, 1);
    await t.pumpWidget(app(false));
    expect(find.byType(StartupProjectionFrame), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('a direct destination interrupts the intro before it paints',
      (t) async {
    final router = GoRouter(routes: [
      GoRoute(
          path: '/', builder: (_, __) => const Scaffold(body: Text('Home'))),
      GoRoute(
          path: '/movie/348',
          builder: (_, __) =>
              const Scaffold(body: Center(child: Text('Alien destination')))),
    ]);
    await t.pumpWidget(MaterialApp.router(
        routerConfig: router,
        builder: (_, child) =>
            StartupProjectionGate(router: router, child: child!)));
    await t.pump(const Duration(milliseconds: 200));
    StartupProjectionScope.maybeOf(t.element(find.text('Home')))!
        .onHomePreparation!(Completer<bool>().future);
    router.go('/movie/348');
    await t.pump();
    await t.pump();
    expect(find.byType(StartupProjectionFrame), findsNothing);
    expect(find.text('Alien destination').hitTestable(), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    router.dispose();
  });

  testWidgets('backgrounding pauses the intro instead of jumping or replaying',
      (t) async {
    await t.pumpWidget(const MaterialApp(
        home: StartupProjectionGate(child: Scaffold(body: Text('Home')))));
    await t.pump(const Duration(milliseconds: 300));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pump();
    final frame =
        t.widget<StartupProjectionFrame>(find.byType(StartupProjectionFrame));
    await t.pump(const Duration(seconds: 4));
    expect(
        t
            .widget<StartupProjectionFrame>(find.byType(StartupProjectionFrame))
            .progress,
        frame.progress);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(find.byType(StartupProjectionFrame), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('a cold direct link is usable without waiting for brand motion',
      (t) async {
    final router = GoRouter(initialLocation: '/movie/348', routes: [
      GoRoute(
          path: '/movie/348',
          builder: (_, __) =>
              const Scaffold(body: Center(child: Text('Alien destination')))),
    ]);
    await t.pumpWidget(MaterialApp.router(
        routerConfig: router,
        builder: (_, child) =>
            StartupProjectionGate(router: router, child: child!)));
    await t.pump();
    expect(find.byType(StartupProjectionFrame), findsNothing);
    expect(find.text('Alien destination').hitTestable(), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    router.dispose();
  });

  testWidgets('Reduce Motion enabled mid-intro dismisses it without replay',
      (t) async {
    Widget app(bool reduced) => MaterialApp(
        home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: const StartupProjectionGate(
                child: Scaffold(body: Text('Home')))));
    await t.pumpWidget(app(false));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(StartupProjectionFrame), findsOneWidget);
    await t.pumpWidget(app(true));
    expect(find.byType(StartupProjectionFrame), findsNothing);
    await t.pumpWidget(app(false));
    await t.pump(const Duration(seconds: 3));
    expect(find.byType(StartupProjectionFrame), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('native iOS launch pixels match the first Flutter F', (t) async {
    final key = GlobalKey();
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(MaterialApp(
        home: RepaintBoundary(
            key: key, child: const StartupProjectionFrame(progress: 0))));
    await t.runAsync(() => precacheImage(
        const AssetImage(StartupProjectionFrame.iconAsset),
        t.element(find.byType(StartupProjectionFrame))));
    await t.pump();
    await t.runAsync(() async {
      final frame = await (key.currentContext!.findRenderObject()
              as RenderRepaintBoundary)
          .toImage();
      final codec = await ui.instantiateImageCodec(await File(
              'ios/Runner/Assets.xcassets/ProjectionLaunch.imageset/LaunchF.png')
          .readAsBytes());
      final native = (await codec.getNextFrame()).image;
      expect(native.width, 88);
      expect(native.height, 88);
      final a = (await frame.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      final b = (await native.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      var difference = 0;
      for (var y = 0; y < 88; y++) {
        for (var x = 0; x < 88; x++) {
          for (var channel = 0; channel < 4; channel++) {
            difference +=
                (a.getUint8(((333 + y) * 390 + 151 + x) * 4 + channel) -
                        b.getUint8((y * 88 + x) * 4 + channel))
                    .abs();
          }
        }
      }
      expect(difference / (88 * 88 * 4), lessThan(.1),
          reason: 'The OS and Flutter must use the same first frame');
      frame.dispose();
      native.dispose();
      codec.dispose();
    });
  });
}
