import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/data/regional_title_info_service.dart';
import 'package:flixie_app/features/movies/presentation/widgets/regional_title_info.dart';

class PreviewData extends RegionalTitleInfoService {
  const PreviewData();
  @override
  Future<Map<String, dynamic>> load(int id, bool isShow, String region) async => {
    'region': 'GB', 'certifications': [isShow ? '15' : '18'],
    'releases': isShow ? [] : [
      {'type': 3, 'date': '1979-09-06', 'certification': '18'},
    ],
  };
}
void main() {
  testWidgets('render implemented regional sections with illustrative metadata', (tester) async {
    await (FontLoader('Manrope')..addFont(rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf'))).load();
    await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 680);
    await tester.binding.setSurfaceSize(const Size(390, 680));
    for (final show in [const bool.fromEnvironment('PREVIEW_SHOW')]) {
      final key = GlobalKey();
      final asset = show ? 'assets/images/guest-favourites/attack-on-titan.jpg' : 'assets/images/why-flixie-alien.jpg';
      final bytes = await tester.runAsync(() => File(asset).readAsBytes());
      final image = await tester.runAsync(() async => (await (await ui.instantiateImageCodec(bytes!)).getNextFrame()).image);
      await tester.pumpWidget(MaterialApp(theme: AppTheme.darkTheme,
        home: RepaintBoundary(key: key, child: Scaffold(body: SafeArea(child: Padding(
          padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('SECTION PREVIEW · SAMPLE DATA', style: TextStyle(fontSize: 11, color: FlixieColors.light)),
            const SizedBox(height: 24),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 90, height: 135, child: RawImage(image: image, fit: BoxFit.contain)),
              const SizedBox(width: 18),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(show ? 'Attack on Titan' : 'Alien', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Text(show ? 'Show · Overview' : 'Film · Details', style: const TextStyle(color: FlixieColors.light, fontSize: 14)),
              ])),
            ]),
            const SizedBox(height: 32),
            RegionalTitleInfo(id: show ? 1429 : 348, region: 'GB', isShow: show, service: const PreviewData()),
          ])))))));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).markNeedsPaint();
      await tester.pump();
      await tester.runAsync(() async {
        final rendered = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 2);
        final png = await rendered.toByteData(format: ui.ImageByteFormat.png);
        await File('output/regional-title-preview/${show ? 'show' : 'film'}.png').writeAsBytes(png!.buffer.asUint8List());
        rendered.dispose();
      });
      await tester.pumpWidget(const SizedBox());
      image!.dispose();
    }
    tester.view.resetPhysicalSize(); tester.view.resetDevicePixelRatio();
    await tester.binding.setSurfaceSize(null);
  });
}
