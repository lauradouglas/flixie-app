import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final path in [
    'assets/splash/pip/wordmark.png',
    'assets/icon/flixie_text_black.png',
    for (final suffix in ['', '@2x', '@3x'])
      'ios/Runner/Assets.xcassets/PipStartupBrand.imageset/LaunchImage$suffix.png',
    for (final density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi'])
      'android/app/src/main/res/drawable-$density/splash.png',
  ]) {
    testWidgets('startup suffix keeps its approved optical balance: $path',
        (t) async {
      await t.runAsync(() async {
        final codec =
            await ui.instantiateImageCodec(await File(path).readAsBytes());
        final frame = await codec.getNextFrame();
        final image = frame.image;
        try {
          final data =
              (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
          int bottom(double left, double right, bool purple) {
            var result = -1;
            for (var y = 0; y < image.height; y++) {
              for (var x = (image.width * left).ceil();
                  x < (image.width * right).floor();
                  x++) {
                final i = (y * image.width + x) * 4;
                final red = data.getUint8(i);
                final green = data.getUint8(i + 1);
                final blue = data.getUint8(i + 2);
                if (data.getUint8(i + 3) > 200 &&
                    (purple
                        ? blue > 180 && red > 60 && red < 200 && green < 150
                        : path.endsWith('flixie_text_black.png')
                            ? red < 80 && green < 80 && blue < 80
                            : red > 220 && green > 220 && blue > 220)) {
                  result = y;
                }
              }
            }
            expect(result, greaterThan(0),
                reason: 'The letter stem must exist');
            return result;
          }

          final flixBaseline = bottom(.32, .36, false);
          final ieBaseline = bottom(.67, .70, true);
          // The user requested a tiny upward nudge on 24 November 2026.
          // Keep its optical balance close across native densities.
          expect(ieBaseline - flixBaseline,
              inInclusiveRange(0, 1.5 * image.width / 162),
              reason:
                  'The suffix must sit close to flix without looking dropped');
        } finally {
          image.dispose();
          codec.dispose();
        }
      });
    });
  }
}
