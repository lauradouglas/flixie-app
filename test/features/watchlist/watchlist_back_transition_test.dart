import 'dart:ui' as ui;

import 'package:flixie_app/app/router/flixie_tablet_navigation.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/navigation/instant_swipe_page.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/watchlist_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/watchlist_auth.dart';

const _homeColor = Color(0xFFFF0000);

Future<void> _expectWatchlistCoversHome(
    WidgetTester tester, GlobalKey capture, Color background) async {
  // Sample an empty part of the outgoing page, where Home used to bleed through.
  final boundary =
      capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final pixel = await tester.runAsync(() async {
    final image = await boundary.toImage();
    try {
      final bytes =
          (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      final offset = (2 * image.width + image.width - 4) * 4;
      return bytes.buffer.asUint8List(bytes.offsetInBytes + offset, 4).toList();
    } finally {
      image.dispose();
    }
  });
  expect(
      pixel,
      [
        (background.r * 255).round(),
        (background.g * 255).round(),
        (background.b * 255).round(),
        255,
      ],
      reason: 'Watchlist must stay opaque while the previous route is painted');
}

void main() {
  for (final theme in [AppTheme.darkTheme, AppTheme.lightTheme]) {
    for (final size in [const Size(390, 844), const Size(1194, 834)]) {
      testWidgets('back keeps Watchlist opaque at $size / ${theme.brightness}',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        SharedPreferences.setMockInitialValues({});
        final auth = TestAuth()..ids = [];
        final capture = GlobalKey();
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          auth.dispose();
        });
        await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: RepaintBoundary(
            key: capture,
            child: MaterialApp(
              theme: theme,
              home: Builder(
                  builder: (context) => Scaffold(
                        backgroundColor: _homeColor,
                        body: Center(
                            child: TextButton(
                          onPressed: () => Navigator.of(context).push(
                            const InstantSwipePage<void>(
                                child: FlixieTabletRouteFrame(
                              watchlist: true,
                              child: WatchlistScreen(),
                            )).createRoute(context),
                          ),
                          child: const Text('Open Watchlist'),
                        )),
                      )),
            ),
          ),
        ));
        await tester.tap(find.text('Open Watchlist'));
        await tester.pumpAndSettle();
        final background =
            tester.element(find.byType(WatchlistScreen)).colors.background;
        final initialLeft = tester.getTopLeft(find.byType(WatchlistScreen)).dx;
        final gesture = await tester.startGesture(Offset(1, size.height / 2));
        await gesture.moveBy(const Offset(24, 0));
        await gesture.moveBy(Offset(size.width * .25, 0));
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.getTopLeft(find.byType(WatchlistScreen)).dx,
            greaterThan(initialLeft));
        await _expectWatchlistCoversHome(tester, capture, background);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(find.byType(WatchlistScreen), findsOneWidget);
        expect(tester.getTopLeft(find.byType(WatchlistScreen)).dx, initialLeft);
        await tester.tap(find.byType(BackButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        expect(tester.getTopLeft(find.byType(WatchlistScreen)).dx,
            greaterThan(initialLeft));
        await _expectWatchlistCoversHome(tester, capture, background);
        await tester.pumpAndSettle();
        expect(find.byType(WatchlistScreen), findsNothing);
        expect(find.text('Open Watchlist'), findsOneWidget);
        await tester.tap(find.text('Open Watchlist'));
        await tester.pumpAndSettle();
        final complete = await tester.startGesture(Offset(1, size.height / 2));
        await complete.moveBy(const Offset(24, 0));
        await complete.moveBy(Offset(size.width * .7, 0));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.getTopLeft(find.byType(WatchlistScreen)).dx,
            greaterThan(initialLeft + size.width / 2));
        await _expectWatchlistCoversHome(tester, capture, background);
        await complete.up();
        await tester.pumpAndSettle();
        expect(find.byType(WatchlistScreen), findsNothing);
        expect(find.text('Open Watchlist'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
