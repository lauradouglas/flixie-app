import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_startup_gate.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(844, 390),
    const Size(834, 1194)
  ]) {
    for (final reduced in [false, true]) {
      testWidgets(
          'launch settles in the actual header at $size reduced=$reduced',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final target = GlobalKey();
        var complete = false;
        var reveals = 0;
        var taps = 0;
        late StateSetter update;
        await tester.pumpWidget(MaterialApp(
            theme: AppTheme.darkTheme,
            home: MediaQuery(
                data: MediaQueryData(
                    size: size,
                    padding: const EdgeInsets.only(top: 35, bottom: 20),
                    textScaler: const TextScaler.linear(2),
                    disableAnimations: reduced),
                child: StatefulBuilder(builder: (context, setState) {
                  update = setState;
                  return HomeStartupGate(
                      wordmarkKey: target,
                      onRevealed: () => reveals++,
                      onCompleted: () => setState(() => complete = true),
                      child: Scaffold(
                          appBar: AppBar(
                              title: SizedBox(
                                  key: target,
                                  width: 84,
                                  height: 84 / StartupWordmark.aspectRatio,
                                  child: Opacity(
                                      opacity: complete ? 1 : 0,
                                      child:
                                          const StartupWordmark(width: 84)))),
                          body: TextButton(
                              onPressed: () => taps++,
                              child: const Text('Open Home content'))));
                }))));
        await tester.pump();
        final flight = find.byType(StartupWordmark).last;
        final start = tester.getRect(flight);
        expect(start.center.dx, closeTo(size.width / 2, 1));
        expect(start.center.dy, closeTo(size.height / 2, 1));
        expect(find.text('Open Home content').hitTestable(), findsNothing);
        await tester
            .pump(); // Start the first animation tick before advancing time.
        await tester.pump(const Duration(milliseconds: 80));
        final moving = tester.getRect(flight);
        if (reduced) {
          expect(moving.center, start.center);
        } else {
          expect(moving.top, lessThan(start.top));
        }
        await tester.pump(const Duration(milliseconds: 650));
        expect(complete, isTrue);
        expect(reveals, 1);
        expect(find.byType(StartupWordmark), findsOneWidget);
        final settled = tester.getRect(find.byType(StartupWordmark));
        expect(settled, tester.getRect(find.byKey(target)));
        await tester.ensureVisible(find.text('Open Home content'));
        await tester.tap(find.text('Open Home content'));
        expect(taps, 1);
        update(() {});
        await tester.pump(const Duration(seconds: 2));
        expect(reveals, 1);
        expect(find.byType(StartupWordmark), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
  testWidgets(
      'a root deep link interrupts a retained branch flight immediately',
      (tester) async {
    final rootKey = GlobalKey<NavigatorState>();
    final target = GlobalKey();
    final router = GoRouter(navigatorKey: rootKey, routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => Scaffold(body: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/',
              builder: (_, __) => HomeStartupGate(
                  wordmarkKey: target,
                  child: Scaffold(
                      appBar: AppBar(
                          title: SizedBox(
                              key: target,
                              width: 84,
                              height: 84 / StartupWordmark.aspectRatio,
                              child: const Opacity(
                                  opacity: 0,
                                  child: StartupWordmark(width: 84)))),
                      body: const Text('Retained Home'))),
              routes: [
                GoRoute(
                    path: 'movie/:id',
                    parentNavigatorKey: rootKey,
                    pageBuilder: (_, __) => const NoTransitionPage(
                        child: Scaffold(
                            body: Center(child: Text('Alien destination')))))
              ],
            )
          ])
        ],
      )
    ]);
    await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.darkTheme, routerConfig: router));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    router.push('/movie/348');
    await tester.pump();
    await tester.pump();
    expect(find.text('Alien destination').hitTestable(), findsOneWidget);
    expect(find.byType(StartupWordmark).hitTestable(), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    router.dispose();
  });

  testWidgets('inactive Home does not cover a deep link or start a flight',
      (tester) async {
    var completes = 0;
    await tester.pumpWidget(MaterialApp(
        home: Stack(children: [
      TickerMode(
          enabled: false,
          child: HomeStartupGate(
              onCompleted: () => completes++,
              child: const Text('Background Home'))),
      const Text('Movie destination'),
    ])));
    await tester.pump();
    expect(find.byType(StartupWordmark), findsNothing);
    expect(find.text('Movie destination').hitTestable(), findsOneWidget);
    expect(completes, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
