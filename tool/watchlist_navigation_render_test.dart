// Offline visual verification; no live accounts or network API.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/widgets/find_tonights_film_section.dart';
import '../test/support/pick_navigation_fixture.dart';

void main() {
  testWidgets('render contextual picker controls and production navigation',
      (t) async {
    for (final family in [
      'Manrope',
      'Roboto',
      '.SF Pro Display',
      '.SF Pro Text',
      '.SF UI Display',
      '.SF UI Text',
      'CupertinoSystemText',
      'CupertinoSystemDisplay',
      'Ahem'
    ]) {
      await (FontLoader(family)
            ..addFont(
                rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
          .load();
    }
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    final output =
        Directory('build/verification/watchlist-navigation-20261211/renders')
          ..createSync(recursive: true);
    for (final (name, path, size, scale) in [
      ('social-phone', '/social', const Size(402, 874), 1.0),
      ('watchlist-phone', '/watchlist', const Size(402, 874), 1.0),
      ('group-phone', '/groups/fixture-group', const Size(402, 874), 1.0),
      (
        'group-small-large-text',
        '/groups/fixture-group',
        const Size(320, 568),
        2.0
      ),
      ('social-small-large-text', '/social', const Size(320, 568), 2.0),
      ('watchlist-tablet', '/watchlist', const Size(1194, 834), 1.0),
      ('home-controls-phone', '', const Size(402, 874), 1.0),
      ('home-controls-small-large-text', '', const Size(320, 568), 2.0),
      ('home-controls-landscape', '', const Size(874, 402), 1.0),
    ]) {
      SharedPreferences.setMockInitialValues({});
      final f = PickNavigationFixture();
      await f.install();
      if (path.isNotEmpty) f.router.go(path);
      t.view.physicalSize = size;
      final key = GlobalKey();
      final screen = path.isEmpty
          ? MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.darkTheme,
              home: Builder(
                  builder: (context) => MediaQuery(
                      data: MediaQuery.of(context)
                          .copyWith(textScaler: TextScaler.linear(scale)),
                      child: Scaffold(
                          backgroundColor: context.colors.background,
                          appBar:
                              AppBar(title: const Text('Home picker controls')),
                          body: SingleChildScrollView(
                              child: HomePickActions(
                                  onPickForMe: () {},
                                  onPickTogether: () {}))))))
          : f.app(textScale: scale);
      await t.pumpWidget(RepaintBoundary(key: key, child: screen));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: name);
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await t.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('${output.path}/$name.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
      await t.pumpWidget(const SizedBox.shrink());
      f.dispose();
    }
  });
}
