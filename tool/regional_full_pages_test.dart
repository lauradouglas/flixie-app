// Offline website capture: fictional viewer, actual TV detail screen.
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:file/memory.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/watchlist_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/watch_requests_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/community_space_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/movie_detail_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/show_detail_screen.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../patrol_test/support/store_screenshot_fixture.dart';
import '../test/support/api_fixture.dart';

class OfflineWebsiteImages implements BaseCacheManager {
  final files = MemoryFileSystem();
  @override
  Stream<FileResponse> getFileStream(String url,
      {String? key,
      Map<String, String>? headers,
      bool withProgress = false}) async* {
    final name = Uri.parse(url).pathSegments.last;
    final source = File(name == '2s6IPLtfw0GiMxlJznb1TkA6KXk.jpg'
        ? 'output/corporate-tablet-2026-10-28/newsroom-poster.jpg'
        : 'output/corporate-tablet-2026-10-28/fixtures/$name');
    if (!source.existsSync())
      throw StateError('Missing offline website artwork: $url');
    final file = files.file('/$name')
      ..writeAsBytesSync(source.readAsBytesSync());
    yield FileInfo(file, FileSource.Cache, DateTime(2030), url);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('capture purpose-specific website screens with fictional data',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    CachedNetworkImageProvider.defaultCacheManager = OfflineWebsiteImages();
    PaintingBinding.instance.imageCache.maximumSize = 2000;
    PaintingBinding.instance.imageCache.maximumSizeBytes = 1024 * 1024 * 1024;
    for (final font in [
      'Manrope',
      'Roboto',
      '.SF Pro Display',
      '.SF Pro Text',
      'Ahem'
    ]) {
      await (FontLoader(font)
            ..addFont(
                rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
          .load();
    }
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
    final fixture = StoreScreenshotFixture();
    useApiFixture(MockClient((request) async {
      if (request.url.path.endsWith('/regional-info'))
        return http.Response(
            jsonEncode({
              'region': 'GB',
              'certifications': request.url.path.contains('/movies/')
                  ? ['12', '12A']
                  : ['15'],
              'releases': request.url.path.contains('/movies/')
                  ? [
                      {'type': 3, 'date': '2014-11-07', 'certification': '12A'},
                      {'type': 4, 'date': '2015-03-16', 'certification': '12'},
                      {'type': 5, 'date': '2015-03-30', 'certification': '12'}
                    ]
                  : []
            }),
            200,
            headers: {'content-type': 'application/json'});

      if (request.url.path.endsWith('/discover'))
        return http.Response(
            jsonEncode({
              'items': [
                for (final movie
                    in screenshotMovies.where((m) => m['id'] != 1368337))
                  {
                    'id': movie['id'],
                    'title': movie['title'],
                    'kind': 'movie',
                    'posterPath': movie['posterPath'],
                    'average': 8.6,
                    'count': 24
                  },
                {
                  'id': 15621,
                  'title': 'The Newsroom',
                  'kind': 'show',
                  'posterPath': screenshotShow['posterPath'],
                  'average': 8.4,
                  'count': 18
                }
              ],
              'nextOffset': null
            }),
            200,
            headers: {'content-type': 'application/json'});
      final copy = http.Request(request.method, request.url)
        ..headers.addAll(request.headers)
        ..bodyBytes = request.bodyBytes;
      final response =
          await http.Response.fromStream(await fixture.client.send(copy));
      dynamic avatars(dynamic value) {
        if (value is List) return value.map(avatars).toList();
        if (value is Map) {
          final result = value.map((key, item) => MapEntry(key, avatars(item)));
          if (result['username'] is String) {
            final key = result['username'] == 'jamie' ? 'astronaut' : 'cat';
            result['avatar'] = {
              'id': key == 'astronaut' ? 1 : 2,
              'key': key,
              'displayName': key,
              'storagePath': 'offline/$key',
              'imageUrl': 'https://fixtures.flixie.invalid/$key.png'
            };
          }
          return result;
        }
        return value;
      }

      return http.Response(
          jsonEncode(avatars(jsonDecode(response.body))), response.statusCode,
          headers: response.headers);
    }));
    final auth = StoreScreenshotAuth();
    Future<void> settleArtwork() async {
      await tester.pumpAndSettle();
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pumpAndSettle();
    }

    const show = bool.fromEnvironment('PREVIEW_SHOW');
    final page = show
        ? const ShowDetailScreen(showId: '15621')
        : const MovieDetailScreen(movieId: '157336');
    const size = Size(440, 900);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    await tester.binding.setSurfaceSize(size);
    final router =
        GoRouter(routes: [GoRoute(path: '/', builder: (_, __) => page)]);
    final key = GlobalKey();
    await tester.pumpWidget(
        RepaintBoundary(key: key, child: storeScreenshotApp(auth, router)));
    await settleArtwork();
    Future<void> capture(String suffix) async {
      (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
          .markNeedsPaint();
      await tester.pump();
      await tester.runAsync(() async {
        final image = await (key.currentContext!.findRenderObject()!
                as RenderRepaintBoundary)
            .toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
                'output/regional-full-pages/${show ? 'show' : 'film'}-$suffix.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    if (!const bool.fromEnvironment('CAPTURE_SECTION')) await capture('top');
    if (!show) {
      await Scrollable.ensureVisible(tester.element(find.text('Details').first),
          alignment: 0.15);
      await settleArtwork();
      await tester.tap(find.text('Details').first);
      await settleArtwork();
    }
    final heading = find.text(show ? 'Age rating' : 'Age rating & releases');
    for (var n = 0; n < 15 && heading.evaluate().isEmpty; n++) {
      final states = find
          .byType(Scrollable)
          .evaluate()
          .map((e) => (e as StatefulElement).state)
          .whereType<ScrollableState>()
          .where((s) => s.position.axis == Axis.vertical)
          .toList();
      for (final state in states) {
        state.position.jumpTo((state.position.pixels + 450)
            .clamp(0.0, state.position.maxScrollExtent));
      }
      await settleArtwork();
    }
    expect(heading, findsOneWidget);
    await Scrollable.ensureVisible(tester.element(heading), alignment: 0.35);
    await settleArtwork();
    expect(tester.takeException(), isNull);
    await capture('section');
    await tester.pumpWidget(const SizedBox());
    router.dispose();
    auth.dispose();
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    await tester.binding.setSurfaceSize(null);
  });
}
