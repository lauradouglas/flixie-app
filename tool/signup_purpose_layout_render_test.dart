import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/features/authentication/signup_journey_test.dart'
    show JourneyAuth, JourneyData, pumpJourney;

void main() {
  testWidgets('render the signup chooser with Pip beside its heading',
      (tester) async {
    for (final family in ['Manrope', 'Roboto', '.SF Pro Display', 'Ahem']) {
      await (FontLoader(family)
            ..addFont(
                rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
          .load();
    }
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
    final output = Directory('design/signup-purpose-2026-11-07')
      ..createSync(recursive: true);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final spec in [
      (name: 'phone', size: const Size(390, 844), scale: 1.0),
      (name: 'small-large-text', size: const Size(320, 568), scale: 2.0),
      (name: 'tablet', size: const Size(1024, 768), scale: 1.0),
      (name: 'landscape-large-text', size: const Size(844, 390), scale: 2.0),
    ]) {
      // This offline test entrypoint is outside the analyzer's test/ directory.
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = spec.size;
      tester.platformDispatcher.textScaleFactorTestValue = spec.scale;
      final boundary = GlobalKey();
      final auth = JourneyAuth();
      final router = await pumpJourney(tester, 'home', JourneyData(), auth,
          boundary: boundary);
      try {
        await tester.runAsync(() => precacheImage(
            ResizeImage.resizeIfNeeded(
                312, null, const AssetImage('assets/splash/pip/ticket.png')),
            tester.element(find.byKey(const ValueKey('signup-purpose-pip')))));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.runAsync(() async {
          final pixels = await (boundary.currentContext!.findRenderObject()
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 1.5);
          final data = await pixels.toByteData(format: ui.ImageByteFormat.png);
          await File('${output.path}/${spec.name}.png')
              .writeAsBytes(data!.buffer.asUint8List());
          pixels.dispose();
        });
      } finally {
        await tester.pumpWidget(const SizedBox());
        router.dispose();
        auth.dispose();
      }
    }
  });
}
