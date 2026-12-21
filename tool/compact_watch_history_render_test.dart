// Offline captures of the production Watched screen, without live account data.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import '../test/support/watch_history_navigation_fixture.dart';

void main() {
  testWidgets('capture compact history on phone, landscape and tablet',
      (tester) async {
    for (final family in ['Manrope', 'Roboto', '.SF Pro Text', 'Ahem']) {
      await (FontLoader(family)
            ..addFont(
                rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
          .load();
    }
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final output =
        Directory('build/verification/compact-watch-history-20261219')
          ..createSync(recursive: true);
    for (final (name, size, scale, light) in [
      ('phone-dark', const Size(390, 844), 1.0, false),
      ('phone-light', const Size(430, 932), 1.0, true),
      ('small-phone-large-text', const Size(320, 568), 2.0, false),
      ('landscape-large-text', const Size(844, 390), 2.0, false),
      ('tablet-large-text', const Size(1024, 768), 2.0, true),
    ]) {
      final fixture = WatchHistoryNavigationFixture(showUnratedExample: true);
      await fixture.install();
      fixture.router.go('/watchlist?view=watched');
      tester.view.physicalSize = size;
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: fixture.app(textScale: scale, light: light),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: name);
      Future<void> capture(String filename) async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('${output.path}/$filename.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await capture(name);
      if (name == 'phone-dark') {
        expect(find.text('Date unsure'), findsOneWidget);
        expect(find.text('No rating'), findsOneWidget);
        await tester.tap(find.text('2 watches'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Your history with this film'), findsOneWidget);
        expect(find.text('18 December 2026'), findsOneWidget);
        expect(find.text('31 October 2025'), findsOneWidget);
        expect(find.text('Retry reflections'), findsNothing);
        await capture('rewatch-history');
      } else if (scale > 1) {
        await tester.ensureVisible(find.text('2 watches'));
        await tester.pumpAndSettle();
        expect(find.text('2 watches').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        await capture('$name-scrolled');
      }
      await tester.pumpWidget(const SizedBox.shrink());
      fixture.dispose();
    }
  });
}
