// Illustrative title values rendered with the actual production detail widgets.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/features/movies/presentation/widgets/film_info_card.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_detail_metadata.dart';
import 'package:flixie_app/features/pick_for_us/widgets/pick_language_sheet.dart';

void main() {
  testWidgets('render original language placement', (tester) async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
    await tester.binding.setSurfaceSize(const Size(1120, 880));
    tester.view.physicalSize = const Size(1120, 880);
    tester.view.devicePixelRatio = 1;
    final key = GlobalKey();
    Widget panel(String title, String subtitle, Widget body) => Expanded(
        child: Padding(
            padding: const EdgeInsets.all(10),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(subtitle,
                  style:
                      const TextStyle(fontSize: 14, color: Color(0xffb694f5))),
              const SizedBox(height: 18),
              Expanded(
                  child: Material(
                      color: const Color(0xff1e1e31),
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                          padding: const EdgeInsets.all(14), child: body))),
            ])));
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: RepaintBoundary(
            key: key,
            child: Scaffold(
                body: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Original language, clearly labelled',
                              style: TextStyle(
                                  fontSize: 30, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 8),
                          const Text(
                              'Placement preview · actual Flixie widgets with illustrative title metadata',
                              style: TextStyle(fontSize: 14)),
                          const SizedBox(height: 24),
                          Expanded(
                              child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                panel(
                                    'Film · Parasite',
                                    'Details → film information',
                                    const SingleChildScrollView(
                                        child: FilmInfoCard(
                                            movie: Movie(
                                                id: 496243,
                                                title: 'Parasite',
                                                originalLanguage: 'ko',
                                                budget: 11400000),
                                            director: 'Bong Joon-ho',
                                            writers: [
                                          'Bong Joon-ho',
                                          'Han Jin-won'
                                        ],
                                            producers: []))),
                                panel(
                                    'Show · Dark',
                                    'Overview → Show info',
                                    const SingleChildScrollView(
                                        child: ShowInfoSection(
                                            show: TvShow(
                                                id: 70523,
                                                name: 'Dark',
                                                originalLanguage: 'de',
                                                status: 'Ended',
                                                firstAirDate: '2017-12-01',
                                                lastAirDate: '2020-06-27',
                                                networks: ['Netflix']),
                                            credits: []))),
                                panel(
                                    'Pick for me',
                                    'Your evening → Original language',
                                    const PickLanguageSheet(
                                        selected: ['en', 'ja'])),
                              ])),
                        ]))))));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      final image = await (key.currentContext!.findRenderObject()!
              as RenderRepaintBoundary)
          .toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory('output/original-language').create(recursive: true);
      await File('output/original-language/placement.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    await tester.binding.setSurfaceSize(null);
  });
}
