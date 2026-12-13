import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';

// Intentional source artwork generation, not a golden-baseline update.
// flutter test tool/render_startup_brand_test.dart
void main() {
  testWidgets('render the approved native wordmark and Android system F',
      (tester) async {
    // Preserve the approved lettering and stem height, with the user's tiny
    // upward nudge to the coloured suffix (24 November 2026).
    const suffixLift = .75; // Logical pixels at the 162-point launch width.
    final alignedWordmark = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(
          await File('tool/branding/wordmark-source.png').readAsBytes());
      final source = (await codec.getNextFrame()).image;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const split = 174.0;
      final left = Rect.fromLTWH(0, 0, split, source.height.toDouble());
      final right = Rect.fromLTWH(
          split, 0, source.width - split, source.height.toDouble());
      canvas.drawImageRect(source, left, left, Paint());
      const suffixScale = 60 / 61;
      final suffix = Rect.fromLTWH(
          split,
          32 - 32 * suffixScale - suffixLift * source.width / 162,
          right.width,
          right.height * suffixScale);
      canvas.drawImageRect(
          source, right, suffix, Paint()..filterQuality = FilterQuality.high);
      final picture = recorder.endRecording();
      final aligned = await picture.toImage(source.width, source.height);
      final bytes = (await aligned.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
      await File(StartupWordmark.darkAsset).writeAsBytes(bytes);
      if (Platform.environment['WORDMARK_CAPTURE'] == '1') {
        final previewRecorder = ui.PictureRecorder();
        Canvas(previewRecorder)
          ..drawColor(FlixieColors.background, BlendMode.src)
          ..drawImageRect(
              aligned,
              Rect.fromLTWH(
                  0, 0, aligned.width.toDouble(), aligned.height.toDouble()),
              Rect.fromCenter(
                  center: const Offset(142, 76),
                  width: 162,
                  height: 162 * aligned.height / aligned.width),
              Paint()..filterQuality = FilterQuality.high);
        final previewPicture = previewRecorder.endRecording();
        final preview = await previewPicture.toImage(284, 152);
        final png = await preview.toByteData(format: ui.ImageByteFormat.png);
        await File('/private/tmp/flixie-wordmark-adjusted.png')
            .writeAsBytes(png!.buffer.asUint8List());
        preview.dispose();
        previewPicture.dispose();
      }
      aligned.dispose();
      picture.dispose();
      source.dispose();
      codec.dispose();
      return bytes;
    });
    final key = GlobalKey();
    Future<void> show(Widget child) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: Center(
            child: RepaintBoundary(
                key: key,
                child:
                    Material(type: MaterialType.transparency, child: child))),
      ));
      final context = tester.element(find.byKey(key));
      await tester.runAsync(() async {
        await precacheImage(MemoryImage(alignedWordmark!), context);
        await precacheImage(
            const AssetImage(StartupWordmark.darkAsset), context);
        await precacheImage(
            const AssetImage('assets/icon/flixie_f_transparent.png'), context);
      });
      await tester.pump();
    }

    Future<void> save(String path, double scale) async {
      final image = await (key.currentContext!.findRenderObject()
              as RenderRepaintBoundary)
          .toImage(pixelRatio: scale);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(path).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    }

    const densities = {
      'mdpi': 1.0,
      'hdpi': 1.5,
      'xhdpi': 2.0,
      'xxhdpi': 3.0,
      'xxxhdpi': 4.0
    };
    // Image.memory uses the just-generated artwork even if this test process
    // bundled the previous asset. Bounds and fit match StartupWordmark exactly.
    await show(SizedBox(
        width: StartupWordmark.launchWidth,
        height: StartupWordmark.launchHeight,
        child: Image.memory(alignedWordmark!, fit: BoxFit.contain)));
    await tester.runAsync(() async {
      for (final scale in [1, 2, 3]) {
        await save(
            'ios/Runner/Assets.xcassets/PipStartupBrand.imageset/LaunchImage${scale == 1 ? '' : '@${scale}x'}.png',
            scale.toDouble());
      }
      for (final density in densities.entries) {
        await save(
            'android/app/src/main/res/drawable-${density.key}/splash.png',
            density.value);
      }
    });
    // Android 12 owns this icon slot. Keep the F inside the system safe circle.
    await show(const SizedBox(
        width: 288,
        height: 288,
        child: Center(
            child: SizedBox(
                width: 144,
                height: 144,
                child: Image(
                    image: AssetImage('assets/icon/flixie_f_transparent.png'),
                    fit: BoxFit.contain)))));
    await tester.runAsync(() async {
      for (final density in densities.entries) {
        for (final night in ['', 'night-']) {
          await save(
              'android/app/src/main/res/drawable-$night${density.key}/android12splash.png',
              density.value);
        }
      }
    });
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
