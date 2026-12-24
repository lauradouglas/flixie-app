import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/core/widgets/startup_projection.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

void main() {
  testWidgets('capture the approved splash with loading dots', (t) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    for (final view in [
      ('phone', const Size(430, 932), false),
      ('small-large-text', const Size(320, 568), false),
      ('landscape', const Size(844, 390), false),
      ('tablet-reduced', const Size(834, 1194), true),
    ]) {
      t.view.physicalSize = view.$2;
      final key = GlobalKey();
      await t.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          home: MediaQuery(
              data: MediaQueryData(
                  size: view.$2,
                  disableAnimations: view.$3,
                  textScaler: const TextScaler.linear(2)),
              child: RepaintBoundary(
                  key: key,
                  child: const ColoredBox(
                      color: FlixieColors.background,
                      child: StartupProjectionFrame(showLoading: true))))));
      await t.runAsync(() async {
        final context = key.currentContext!;
        await Future.wait([
          precacheImage(
              const AssetImage(StartupProjectionFrame.iconAsset), context),
          precacheImage(const AssetImage(StartupWordmark.darkAsset), context),
        ]);
      });
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull, reason: view.$1);
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await t.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file =
            File('build/verification/splash-dots-20261210/${view.$1}.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
      await t.pumpWidget(const SizedBox());
    }
  });
}
