// Local visual verification using the app's real cached YouTube thumbnail bytes.
// The public metadata/temporary thumbnail cache is prepared by the release task;
// this does not fetch videos, call a backend, or modify an account.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/models/title_video.dart';
import 'package:flixie_app/features/movies/presentation/widgets/title_videos_section.dart';
import 'package:flixie_app/l10n/localization.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final source = jsonDecode(
      File('build/releases/ios/2.0.19-195/live-video-results.json')
          .readAsStringSync()) as Map<String, dynamic>;
  List<TitleVideo> sample(String title, List<String> ids) {
    final data = (source['samples'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((row) => row['title'] == title)['response'];
    final videos = TitleVideo.parseResult(data,
        titleId: data['titleId'],
        isShow: data['mediaType'] == 'tv',
        region: data['region']);
    return ids.map((id) => videos.firstWhere((v) => v.id == id)).toList();
  }

  final alien = sample('Alien', ['rs2I7jkFqvg', 'SNVy9Woniqk']);
  final severance = sample('Severance', ['yJ_zI1h7B28', 'qyGeQK6PeTE']);
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });
  for (final view in [
    ('phone-alien', const Size(402, 874), 1.0, false, alien),
    ('phone-show-spoilers', const Size(402, 874), 1.0, false, severance),
    ('small-large-text', const Size(320, 568), 2.0, false, alien),
    ('landscape', const Size(844, 390), 1.5, false, alien),
    ('tablet-light', const Size(834, 1194), 1.3, true, severance),
    ('tablet-landscape', const Size(1194, 834), 1.0, false, alien),
  ]) {
    testWidgets('loaded image layout: ${view.$1}', (tester) async {
      tester.view.physicalSize = view.$2;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(() async {
        for (final video in view.$5) {
          final bytes = await File('build/verification/title-videos-polish/'
                  'source/${video.id}.jpg')
              .readAsBytes();
          final image = await decodeImageFromList(bytes);
          PaintingBinding.instance.imageCache.putIfAbsent(
              CachedNetworkImageProvider(video.thumbnailUrl),
              () => OneFrameImageStreamCompleter(
                  Future.value(ImageInfo(image: image))));
        }
      });
      final capture = GlobalKey();
      final scroll = ScrollController();
      var plays = 0;
      await tester.pumpWidget(MaterialApp(
        theme: view.$4 ? AppTheme.lightTheme : AppTheme.darkTheme,
        locale: const Locale('en', 'GB'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: MediaQuery(
          data: MediaQueryData(
              size: view.$2, textScaler: TextScaler.linear(view.$3)),
          child: RepaintBoundary(
            key: capture,
            child: Builder(
              builder: (context) => Scaffold(
                backgroundColor: context.colors.background,
                body: SafeArea(
                  child: SingleChildScrollView(
                    controller: scroll,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: TitleVideosSection(
                          videos: view.$5, onPlay: (_, __) async => plays++),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
          tester
              .widgetList<RawImage>(find.byType(RawImage))
              .where((image) => image.image != null)
              .length,
          2,
          reason: 'Review evidence must contain loaded thumbnails.');
      expect(find.text(view.$5.first.title), findsOneWidget);
      if (view.$5.first.spoilers) {
        expect(find.text('Spoilers'), findsOneWidget);
      }
      Future<void> save(String name) async {
        await tester.runAsync(() async {
          final boundary = capture.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 1);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file =
              File('build/verification/title-video-dates-20261211/$name.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await save(view.$1);
      await tester.ensureVisible(
          find.textContaining('${view.$5.first.channelTitle} · '));
      expect(tester.takeException(), isNull);
      if (view.$1 == 'small-large-text') {
        await tester.pumpAndSettle();
        await save('${view.$1}-bottom');
      }
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('title-video-${view.$5.first.id}')));
      expect(plays, 1);
      await tester.pumpWidget(const SizedBox());
      scroll.dispose();
      PaintingBinding.instance.imageCache.clear();
    });
  }
}
