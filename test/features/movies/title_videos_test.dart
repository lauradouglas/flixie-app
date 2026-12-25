import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/movies/data/title_video_service.dart';
import 'package:flixie_app/features/movies/models/title_video.dart';
import 'package:flixie_app/features/movies/presentation/widgets/title_videos_section.dart';
import 'package:flixie_app/l10n/localization.dart';
import 'package:cached_network_image/cached_network_image.dart';

Map<String, dynamic> videoJson({bool spoilers = false}) => {
      'id': spoilers ? 'VI6zsIz8J0Q' : '40A0xGEPfcU',
      'title': spoilers
          ? 'The Odyssey ending explained: plot details'
          : 'Matt Damon & Anne Hathaway Join Brittany Broski’s Royal Court',
      'channelTitle': spoilers ? 'New Rockstars' : 'Royal Court',
      'category': spoilers ? 'analysis' : 'cast',
      'publishedAt': '2026-07-17T00:00:00Z',
      'durationSeconds': spoilers ? 2844 : 1020,
      'spoilers': spoilers,
      'seasonNumber': null,
    };
List<TitleVideo> videos() => TitleVideo.parseResult({
      'mediaType': 'movie',
      'titleId': 1368337,
      'region': 'GB',
      'items': [videoJson(), videoJson(spoilers: true)]
    }, titleId: 1368337, isShow: false, region: 'GB');

Widget app(List<TitleVideo> items,
        {Future<void> Function(BuildContext, TitleVideo)? onPlay,
        double textScale = 1,
        bool light = false,
        Locale locale = const Locale('en', 'GB'),
        GlobalKey? capture}) =>
    MaterialApp(
      theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: RepaintBoundary(
          key: capture,
          child: Builder(
            builder: (context) => Scaffold(
              backgroundColor: context.colors.background,
              body: SafeArea(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: TitleVideosSection(videos: items, onPlay: onPlay),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });
  tearDown(() => ApiClient.useClientForTesting(null));

  test(
      'movie/show and region identity are checked; malformed or duplicate entries cannot become cards',
      () {
    final data = {
      'mediaType': 'tv',
      'titleId': 95396,
      'region': 'GB',
      'items': [
        videoJson(),
        videoJson(),
        {'id': 'bad'}
      ]
    };
    expect(
        TitleVideo.parseResult(data,
            titleId: 95396, isShow: true, region: 'GB'),
        hasLength(1));
    expect(
        TitleVideo.parseResult(data,
            titleId: 95396, isShow: false, region: 'GB'),
        isEmpty);
    expect(
        TitleVideo.parseResult(data,
            titleId: 95396, isShow: true, region: 'US'),
        isEmpty);
    expect(
        TitleVideo.parseResult(data, titleId: 348, isShow: true, region: 'GB'),
        isEmpty);
  });
  test(
      'analysis and show seasons retain their spoiler label even when the API omits its flag',
      () {
    final data = {
      'mediaType': 'tv',
      'titleId': 95396,
      'region': 'GB',
      'items': [
        {...videoJson(spoilers: true), 'spoilers': false},
        {...videoJson(), 'seasonNumber': 2},
      ]
    };
    final result = TitleVideo.parseResult(data,
        titleId: 95396, isShow: true, region: 'GB');
    expect(result.every((v) => v.spoilers), isTrue);
  });
  test(
      'optional API reads are anonymous, media scoped and hide old-server/outage responses',
      () async {
    var status = 200;
    final paths = <String>[];
    ApiClient.useClientForTesting(MockClient((request) async {
      paths.add(request.url.path);
      expect(request.headers.containsKey('Authorization'), isFalse);
      expect(request.url.queryParameters['region'], 'GB');
      return http.Response(
          jsonEncode({
            'mediaType': 'tv',
            'titleId': 95396,
            'region': 'GB',
            'items': [videoJson()]
          }),
          status,
          headers: {'content-type': 'application/json; charset=utf-8'});
    }));
    const service = TitleVideoService();
    expect(await service.get(95396, isShow: true, region: 'GB'), hasLength(1));
    status = 404;
    expect(await service.get(348, isShow: false, region: 'GB'), isEmpty);
    expect(paths, ['/shows/95396/extras', '/movies/348/extras']);
  });
  testWidgets(
      'no accepted matches means no heading, image, padding or error panel',
      (t) async {
    await t.pumpWidget(app([]));
    await t.pumpAndSettle();
    expect(find.text('Interviews & extras'), findsNothing);
    expect(find.byType(CachedNetworkImage), findsNothing);
    expect(t.getSize(find.byType(TitleVideosSection)).height, 0);
  });
  for (final dateCase in [
    (const Locale('en', 'GB'), '17 Jul 2026', '17 July 2026'),
    (const Locale('en', 'US'), 'Jul 17, 2026', 'July 17, 2026'),
  ]) {
    testWidgets(
        'publisher and publication date replace YouTube in ${dateCase.$1}',
        (t) async {
      final semantics = t.ensureSemantics();
      try {
        final video = videos().first;
        final played = <String>[];
        await t.pumpWidget(app([video],
            locale: dateCase.$1, onPlay: (_, v) async => played.add(v.id)));
        await t.pumpAndSettle();
        expect(find.text('Royal Court · ${dateCase.$2}'), findsOneWidget);
        expect(find.textContaining('YouTube'), findsNothing);
        expect(find.bySemanticsLabel(RegExp('Published ${dateCase.$3}\\.')),
            findsOneWidget);
        await t.tap(find.byKey(ValueKey('title-video-${video.id}')));
        expect(played, [video.id]);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      } finally {
        semantics.dispose();
      }
    });
  }
  testWidgets(
      'all titles and thumbnails stay visible; ordinary and spoiler cards play on their first tap',
      (t) async {
    final played = <String>[];
    await t.pumpWidget(app(videos(), onPlay: (_, v) async => played.add(v.id)));
    await t.pumpAndSettle();
    expect(find.byType(CachedNetworkImage), findsNWidgets(2));
    expect(find.textContaining('plot details'), findsOneWidget);
    expect(find.text('Spoilers'), findsOneWidget);
    expect(find.text('Reveal video'), findsNothing);
    for (final image
        in t.widgetList<CachedNetworkImage>(find.byType(CachedNetworkImage))) {
      expect(image.fit, BoxFit.cover);
    }
    expect(
        t.getSize(find.byKey(const ValueKey('title-video-40A0xGEPfcU'))).width,
        270);
    await t.tap(find.byKey(const ValueKey('title-video-40A0xGEPfcU')));
    expect(played, ['40A0xGEPfcU']);
    final spoiler = find.byKey(const ValueKey('title-video-VI6zsIz8J0Q'));
    await t.ensureVisible(spoiler);
    await t.tap(spoiler);
    expect(played, ['40A0xGEPfcU', 'VI6zsIz8J0Q']);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
      'swiping extras keeps one shadow-free play icon on each thumbnail',
      (t) async {
    t.view.physicalSize = const Size(402, 874);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final items = videos();
    final played = <String>[];
    await t.pumpWidget(app(items, onPlay: (_, v) async => played.add(v.id)));
    await t.pumpAndSettle();

    final first = find.byKey(ValueKey('title-video-image-${items.first.id}'));
    final start = t.getCenter(first);
    final swipe = await t.startGesture(start);
    await swipe.moveBy(const Offset(-24, 0)); // Start the horizontal drag.
    await swipe.moveBy(const Offset(-100, 0));
    await t.pump();
    expect(t.getCenter(first).dx, lessThan(start.dx));
    for (final video in items) {
      final icon = find.descendant(
        of: find.byKey(ValueKey('title-video-${video.id}')),
        matching: find.byIcon(Icons.play_arrow_rounded),
      );
      final image = find.byKey(ValueKey('title-video-image-${video.id}'));
      expect(t.getCenter(icon), t.getCenter(image));
      expect(t.widget<Icon>(icon).shadows, anyOf(isNull, isEmpty));
    }
    await swipe.up();
    await t.pumpAndSettle();
    expect(played, isEmpty);
    await t.tap(find.byKey(ValueKey('title-video-${items.last.id}')));
    expect(played, [items.last.id]);
    await t.pumpWidget(const SizedBox());
  });
  for (final view in [
    ('phone', const Size(430, 932), 1.0, false),
    ('small-large-text', const Size(320, 568), 2.0, false),
    ('landscape', const Size(844, 390), 1.5, false),
    ('tablet-light', const Size(834, 1194), 1.3, true),
  ]) {
    testWidgets('extras wrap and remain reachable on ${view.$1}', (t) async {
      t.view.physicalSize = view.$2;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final key = GlobalKey();
      var plays = 0;
      await t.pumpWidget(app(videos(),
          textScale: view.$3,
          light: view.$4,
          capture: key,
          onPlay: (_, __) async => plays++));
      await t.pumpAndSettle();
      expect(find.text('Interviews & extras'), findsOneWidget);
      await t.ensureVisible(find.textContaining('Royal Court').first);
      expect(t.takeException(), isNull);
      final card = find.byKey(const ValueKey('title-video-40A0xGEPfcU'));
      expect(t.getSize(card).width, greaterThanOrEqualTo(44));
      await t.tap(card);
      expect(plays, 1);
      if (const bool.fromEnvironment('CAPTURE_TITLE_VIDEOS')) {
        await t.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 1);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('build/verification/title-videos/${view.$1}.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      await t.pumpWidget(const SizedBox());
    });
  }
}
