// Inspection captures, deliberately outside the regression suite.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/widgets/season_ratings_previews.dart';
import 'package:flixie_app/features/movies/models/season_rating.dart';
import 'package:flixie_app/features/movies/presentation/widgets/season_ratings_section.dart';

void main() {
  testWidgets('inspect season curve and sheet in supported layouts',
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
    final output = Directory('design/season-ratings-2026-11-09')
      ..createSync(recursive: true);
    for (final spec in [
      ('phone', const Size(390, 844), 1.0, false),
      ('tablet', const Size(820, 1000), 1.0, false),
      ('large-text', const Size(320, 760), 2.0, false),
      ('light', const Size(390, 844), 1.0, true),
      ('eight-seasons', const Size(390, 844), 1.0, false),
    ]) {
      tester.view.physicalSize = spec.$2;
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
          key: key,
          child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: spec.$4 ? AppTheme.lightTheme : AppTheme.darkTheme,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(spec.$3)),
                  child: child!),
              home: spec.$1 == 'eight-seasons'
                  ? Scaffold(
                      appBar: AppBar(title: const Text('Eight-season series')),
                      body: SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: SeasonRatingsSection(
                              data: SeasonRatings(
                                  showId: 1,
                                  seasons: List.generate(
                                      8,
                                      (i) => SeasonRating(
                                          seasonId: i + 1,
                                          seasonNumber: i + 1,
                                          name: 'Season ${i + 1}',
                                          canRate: true,
                                          community: SeasonScore(
                                              average: [
                                                8.6,
                                                8.8,
                                                9.1,
                                                9.5,
                                                9.0,
                                                8.9,
                                                7.1,
                                                4.5
                                              ][i],
                                              count: 42)))),
                              loading: false,
                              failed: false,
                              signedIn: true,
                              onRetry: () {},
                              onRate: (_) {})))
                  : const SeasonRatingsPreview())));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      Future<void> capture(String suffix) async {
        await tester.runAsync(() async {
          final image = await (key.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 1.5);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('${output.path}/${spec.$1}-$suffix.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await capture('curve');
      if (spec.$1 == 'eight-seasons') {
        await tester.pumpWidget(const SizedBox());
        continue;
      }
      await tester.ensureVisible(find.text('Rate this season'));
      await tester.tap(find.text('Rate this season'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await capture('sheet');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
