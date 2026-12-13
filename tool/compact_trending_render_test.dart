import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/home/presentation/widgets/compact_trending_previews.dart';

void main() {
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });
  for (final spec in [
    (name: 'phone-dark', size: const Size(390, 844), scale: 1.0, light: false),
    (name: 'phone-light', size: const Size(390, 844), scale: 1.0, light: true),
    (
      name: 'phone-large-text',
      size: const Size(320, 568),
      scale: 2.0,
      light: false
    ),
    (
      name: 'tablet-dark',
      size: const Size(834, 1194),
      scale: 1.0,
      light: false
    ),
    (name: 'landscape', size: const Size(844, 390), scale: 1.0, light: false),
  ]) {
    testWidgets('capture ${spec.name}', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = spec.size;
      t.platformDispatcher.textScaleFactorTestValue = spec.scale;
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final key = GlobalKey();
      await t.pumpWidget(RepaintBoundary(
          key: key, child: CompactTrendingPreview(light: spec.light)));
      await t.runAsync(() async {
        for (final asset in [
          'assets/images/why-flixie-alien.jpg',
          'assets/images/welcome/past-lives.jpg',
          'assets/images/welcome/grand-budapest-hotel.jpg',
          'assets/splash/pip/wordmark.png',
        ]) {
          await precacheImage(AssetImage(asset), key.currentContext!);
        }
      });
      await t.pumpAndSettle();
      Future<void> capture(String name) async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await t.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('output/compact-trending-2026-11-12/$name.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await capture(spec.name);
      if (spec.name == 'phone-dark') {
        await t.tap(find.text('3 on watchlist'));
        await t.pumpAndSettle();
        await capture('friends-sheet');
      }
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}
