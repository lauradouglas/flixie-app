// This offline render test deliberately uses isolated, in-memory preferences.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../test/support/pick_navigation_fixture.dart';

void main() {
  testWidgets('inspect current Social, Search and Pick navigation surfaces',
      (t) async {
    for (final family in ['Manrope', '.SF Pro Display', 'Roboto']) {
      await (FontLoader(family)
            ..addFont(
                rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
          .load();
    }
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    final output = Directory('design/navigation-2026-11-07')
      ..createSync(recursive: true);
    for (final (name, path, size, scale, light) in [
      ('social-phone', '/social', const Size(390, 844), 1.0, false),
      ('social-small-large-text', '/social', const Size(320, 568), 2.0, false),
      (
        'social-landscape-large-text',
        '/social',
        const Size(844, 390),
        2.0,
        false
      ),
      ('social-tablet', '/social', const Size(1194, 834), 1.0, false),
      ('social-light', '/social', const Size(390, 844), 1.0, true),
      ('search-phone', '/search', const Size(390, 844), 1.0, false),
      ('pick-phone', '/pick-for-us', const Size(390, 844), 1.0, false),
    ]) {
      SharedPreferences.setMockInitialValues({});
      final f = PickNavigationFixture();
      await f.install();
      f.router.go(path);
      t.view.physicalSize = size;
      final key = GlobalKey();
      await t.pumpWidget(RepaintBoundary(
          key: key, child: f.app(textScale: scale, light: light)));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await boundary.toImage(pixelRatio: 1.5);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        await File('${output.path}/$name.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        img.dispose();
      });
      await t.pumpWidget(const SizedBox.shrink());
      f.dispose();
    }
  });
}
