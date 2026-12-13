import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_startup_gate.dart';
import 'support/startup_handoff_fixture.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(844, 390),
    const Size(834, 1194),
  ]) {
    testWidgets('launch flies left into the settled Home header at $size',
        (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final f = StartupHandoffFixture();
      await f.install();
      try {
        await t.pumpWidget(f.app());
        await t.pump();
        f.resolveSession();
        for (var i = 0;
            i < 30 && find.byType(HomeStartupGate).evaluate().isEmpty;
            i++) {
          await t.pump(const Duration(milliseconds: 1));
        }
        expect(find.byType(HomeStartupGate), findsOneWidget);
        await t.pump();
        await t.pump();
        final flight = find.byType(StartupWordmark).last;
        final first = t.getRect(flight);
        expect(first.center.dx, closeTo(size.width / 2, 1));
        var previous = first;
        for (var i = 0; i < 7; i++) {
          await t.pump(const Duration(milliseconds: 80));
          final moving = t.getRect(flight);
          expect(moving.center.dx, lessThanOrEqualTo(previous.center.dx),
              reason: 'The real router must never send the mark to the right');
          expect(moving.center.dy, lessThan(previous.center.dy));
          previous = moving;
        }
        await t.pump(const Duration(milliseconds: 15));
        final landing = t.getRect(flight);
        await t.pump(const Duration(milliseconds: 25));
        expect(find.byType(StartupWordmark), findsOneWidget);
        final settled = t.getRect(find.byType(StartupWordmark));
        expect(landing.left, closeTo(settled.left, .1));
        expect(landing.top, closeTo(settled.top, .1));
        expect(landing.width, closeTo(settled.width, .1));
        expect(landing.height, closeTo(settled.height, .1));
        expect(settled.left, greaterThan(0));
        expect(settled.top, greaterThan(0));
        expect(t.getRect(find.byType(AppBar).first).contains(settled.center),
            true);
        expect(settled.center.dx, lessThan(size.width / 2));
        expect(f.trendingGate.isCompleted, false);
        expect(f.plansGate.isCompleted, false);
        expect(f.libraryGate.isCompleted, false);
        expect(t.takeException(), isNull);
      } finally {
        f.releaseLibrary();
        f.releaseTrending();
        f.releasePlans();
        await t.pump();
        await t.pumpWidget(const SizedBox());
        await f.dispose();
        await t.pump();
      }
    },
        variant: const TargetPlatformVariant(
            {TargetPlatform.iOS, TargetPlatform.android}));
  }
}
