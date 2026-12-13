import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/core/widgets/startup_projection.dart';

// Intentional native first-frame exports, not visual-golden baselines.
void main() {
  testWidgets('export the projection first frame for iOS and Android',
      (t) async {
    final key = GlobalKey();
    Future<void> show(Widget child) async {
      await t.pumpWidget(MaterialApp(
          home: Center(child: RepaintBoundary(key: key, child: child))));
      await t.runAsync(() => precacheImage(
          const AssetImage(StartupProjectionFrame.iconAsset),
          t.element(find.byKey(key))));
      await t.pump();
    }

    Future<void> save(String path, double scale) async {
      final image = await (key.currentContext!.findRenderObject()
              as RenderRepaintBoundary)
          .toImage(pixelRatio: scale);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File(path);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    }

    const icon = Image(
        image: AssetImage(StartupProjectionFrame.iconAsset),
        fit: BoxFit.contain,
        excludeFromSemantics: true);
    await show(const SizedBox.square(
        dimension: StartupProjectionFrame.initialIconSize, child: icon));
    await t.runAsync(() async {
      for (final scale in [1, 2, 3]) {
        await save(
            'ios/Runner/Assets.xcassets/ProjectionLaunch.imageset/'
            'LaunchF${scale == 1 ? '' : '@${scale}x'}.png',
            scale.toDouble());
      }
    });
    const densities = {
      'mdpi': 1.0,
      'hdpi': 1.5,
      'xhdpi': 2.0,
      'xxhdpi': 3.0,
      'xxxhdpi': 4.0
    };
    // The transparent lower half puts the visible 88-point image 45 points
    // above the window centre, exactly matching Flutter's initial frame.
    await show(const SizedBox(
        width: 88,
        height: 178,
        child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox.square(dimension: 88, child: icon))));
    await t.runAsync(() async {
      for (final density in densities.entries) {
        await save(
            'android/app/src/main/res/drawable-${density.key}/'
            'projection_launch.png',
            density.value);
      }
    });
    // Android 12 owns the system slot; the official F fits its safe circle.
    await show(const SizedBox.square(
        dimension: 288,
        child: Stack(children: [
          Positioned(left: 100, top: 55, width: 88, height: 88, child: icon),
        ])));
    await t.runAsync(() async {
      for (final density in densities.entries) {
        await save(
            'android/app/src/main/res/drawable-${density.key}/'
            'projection_system_f.png',
            density.value);
      }
    });
  });
}
