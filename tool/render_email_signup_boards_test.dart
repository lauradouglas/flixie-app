import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('arrange the captured screens without changing their UI',
      (tester) async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
    await tester.runAsync(() async {
      const root = 'output/email-signup-flow-2026-11-15';
      final manifest =
          jsonDecode(File('$root/manifest.json').readAsStringSync()) as List;
      final labels = {for (final m in manifest) m['file']: m['label']};
      for (final group in [
        (
          '01-main-flow',
          'Account → choose your starting point',
          'First two screens: the top and bottom of one scrollable account form.',
          ['01-account-1.png', '01-account-2.png', '03-choose-start.png']
        ),
        (
          '02-watchlist-flow',
          'Optional: start your watchlist',
          'Save a title → optional country, services and alerts → return to setup.',
          [
            '04-watchlist.png',
            '06-country.png',
            '05-services-1.png',
            '05-services-2.png',
            '07-start-updated.png'
          ]
        ),
        (
          '03-diary-favourites',
          'Optional: favourites or your first diary entry',
          'Favourites is a separate choice. Diary: choose a film → editor → saved.',
          [
            '08-favourites.png',
            '09-log-picker.png',
            '10-log-editor-1.png',
            '10-log-editor-2.png',
            '11-log-saved.png'
          ]
        ),
        (
          '04-profile-referral',
          'Optional: referral and avatar choices',
          'Referral is on the account form. Avatars and borders follow account creation.',
          ['02-referral.png', '12-avatar.png', '13-borders.png']
        ),
      ]) {
        const thumbW = 312.0,
            thumbH = 675.2,
            gap = 20.0,
            outer = 28.0,
            height = 855.0;
        final width =
            outer * 2 + group.$4.length * thumbW + (group.$4.length - 1) * gap;
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        canvas.drawColor(const Color(0xff12121f), BlendMode.src);
        void text(String value, double x, double y, double maxWidth,
            double size, Color color,
            {bool bold = false}) {
          final painter = TextPainter(
              textDirection: TextDirection.ltr,
              text: TextSpan(
                  text: value,
                  style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: size,
                      height: 1.3,
                      color: color,
                      fontWeight: bold ? FontWeight.w700 : FontWeight.w400)))
            ..layout(maxWidth: maxWidth);
          painter.paint(canvas, Offset(x, y));
          painter.dispose();
        }

        text(
            group.$2, outer, 20, width - outer * 2, 28, const Color(0xfff4f1fa),
            bold: true);
        text(group.$3, outer, 65, width - outer * 2, 15,
            const Color(0xffb4b5c8));
        for (final item in group.$4.indexed) {
          final x = outer + item.$1 * (thumbW + gap);
          final label = (labels[item.$2] as String)
              .replaceAll(
                  'Create your account — one scrollable page', 'Account form')
              .replaceAll('Optional country, services and alerts',
                  'Services and alerts')
              .replaceAll('Optional first-watch diary editor', 'Diary editor');
          text(label, x, 100, thumbW, 15, const Color(0xffc0a3ff));
          final codec = await ui.instantiateImageCodec(
              File('$root/${item.$2}').readAsBytesSync());
          final image = (await codec.getNextFrame()).image;
          canvas.drawImageRect(
              image,
              Rect.fromLTWH(
                  0, 0, image.width.toDouble(), image.height.toDouble()),
              Rect.fromLTWH(x, 150, thumbW, thumbH),
              Paint()..filterQuality = FilterQuality.high);
          image.dispose();
          codec.dispose();
        }
        final picture = recorder.endRecording();
        final image = await picture.toImage(width.ceil(), height.ceil());
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$root/${group.$1}.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
        image.dispose();
        picture.dispose();
      }
    });
  });
}
