import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watch_soon_previews.dart';

void main() {
  testWidgets(
      'inspect real Watch soon widgets in phone, tablet, landscape and large text',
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
    final output = Directory('design/watch-soon-2026-11-07')
      ..createSync(recursive: true);
    for (final spec in [
      (
        name: 'phone',
        size: const Size(390, 760),
        scale: 1.0,
        home: false,
        light: false
      ),
      (
        name: 'home',
        size: const Size(390, 760),
        scale: 1.0,
        home: true,
        light: false
      ),
      (
        name: 'tablet',
        size: const Size(820, 900),
        scale: 1.0,
        home: false,
        light: false
      ),
      (
        name: 'landscape',
        size: const Size(844, 390),
        scale: 1.0,
        home: true,
        light: false
      ),
      (
        name: 'large-text',
        size: const Size(320, 760),
        scale: 2.0,
        home: false,
        light: false
      ),
      (
        name: 'light',
        size: const Size(390, 760),
        scale: 1.0,
        home: true,
        light: true
      ),
    ]) {
      tester.view.physicalSize = spec.size;
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
          key: key,
          child: MaterialApp(
              theme: spec.light ? AppTheme.lightTheme : AppTheme.darkTheme,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(spec.scale)),
                  child: child!),
              home: WatchSoonPreview(
                  key: ValueKey(spec.name), home: spec.home))));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Alien'), findsOneWidget);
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
    }
  });
}
