import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:flixie_app/features/profile/presentation/widgets/lists_preview_section.dart';

import '../test/features/profile/profile_library_empty_test.dart'
    show EmptyLibraryFixture;

void main() {
  testWidgets('render real Profile empty states across supported layouts',
      (tester) async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final output = Directory('design/profile-empty-states-2026-11-07')
      ..createSync(recursive: true);
    for (final spec in [
      (name: 'phone', size: const Size(390, 760), scale: 1.0, light: false),
      (
        name: 'small-phone',
        size: const Size(320, 760),
        scale: 1.0,
        light: false
      ),
      (
        name: 'large-text',
        size: const Size(320, 900),
        scale: 2.0,
        light: false
      ),
      (name: 'landscape', size: const Size(844, 390), scale: 1.0, light: false),
      (name: 'tablet', size: const Size(1194, 834), scale: 1.0, light: false),
      (name: 'light', size: const Size(390, 760), scale: 1.0, light: true),
    ]) {
      tester.view.physicalSize = spec.size;
      final fixture = EmptyLibraryFixture();
      final key = GlobalKey();
      await http.runWithClient(() async {
        await tester.pumpWidget(RepaintBoundary(
            key: key,
            child: fixture.app(scale: spec.scale, light: spec.light)));
        await tester.pumpAndSettle();
        if (spec.size.width < 900) {
          await tester.ensureVisible(find.byType(ListsPreviewSection));
          fixture.scrollController.jumpTo((fixture.scrollController.offset - 20)
              .clamp(0.0, double.infinity));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1.5);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('${output.path}/${spec.name}.png')
              .writeAsBytes(data!.buffer.asUint8List());
          image.dispose();
        });
        await tester.pumpWidget(const SizedBox());
      }, () => fixture.client);
      fixture.dispose();
    }
  });
}
