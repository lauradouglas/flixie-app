import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';
import 'package:flixie_app/core/widgets/startup_projection.dart';
import 'package:flixie_app/core/widgets/startup_loading_dots.dart';
import 'package:flixie_app/features/authentication/presentation/pages/splash_screen.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_for_you_carousel.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_startup_gate.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_section.dart';
import '../features/home/support/startup_handoff_fixture.dart';

/// Shared native/widget user journey with isolated held Home data.
Future<void> startupHandoffJourney(WidgetTester t) async {
  final f = StartupHandoffFixture()
    ..personalisedPicks = true
    ..recommendationsGate = Completer<void>();
  final binding = t.binding;
  await f.install(artworkServer: binding is LiveTestWidgetsFlutterBinding);
  if (binding is LiveTestWidgetsFlutterBinding) {
    final initialPolicy = binding.framePolicy;
    addTearDown(() => binding.framePolicy = initialPolicy);
    // Discovery paints first; the journey controls its held-data frames.
    binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;
  }
  final captureKey = GlobalKey();
  Future<void> capture(String phase) async {
    if (!const bool.fromEnvironment('STARTUP_CAPTURE')) return;
    final boundary =
        captureKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: t.view.devicePixelRatio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File('${Directory.systemTemp.path}/startup-rail-$phase.png');
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    debugPrint('STARTUP_NATIVE_FRAME=${file.path}');
  }

  try {
    await t.runAsync(warmStartupWordmarks);
    await t.pumpWidget(
        RepaintBoundary(key: captureKey, child: f.app(projection: true)));
    await t.pump();
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(StartupProjectionGate), findsOneWidget);
    expect(find.byType(StartupProjectionFrame), findsNWidgets(2));
    expect(find.byType(StartupLoadingDots), findsNWidgets(2),
        reason: 'Recovery shows loading feedback before Home is ready');
    f.resolveSession();
    // Native pumps wait for real frames. Repeated debug frame round-trips
    // must not consume the held library request's real ten-second deadline.
    await t.pump(const Duration(seconds: 2));
    await t.pump(); // Let the resolved session commit its Home route.
    await t.pump(const Duration(milliseconds: 200));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(StartupProjectionFrame), findsOneWidget,
        reason: 'Held primary data keeps the approved preparation cover');
    await t.pump(const Duration(milliseconds: 1400));
    await t.pump(); // Start the exit controller's first tick.
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byType(StartupProjectionFrame), findsNothing);
    expect(find.byType(SplashScreen), findsNothing);
    final headerWordmark = find.descendant(
        of: find.byType(AppBar), matching: find.byType(StartupWordmark));
    expect(headerWordmark, findsOneWidget);
    expect(f.auth.libraryError, isNull,
        reason: 'The pending fixture must remain inside its request deadline');
    // Empty taste starts on Trending. Explicitly open the independent source
    // whose pending/ready state this journey checks.
    await t.ensureVisible(find.byKey(const ValueKey('home-discovery-forYou')));
    await t.pump();
    expect(find.byKey(const ValueKey('home-discovery-forYou')).hitTestable(),
        findsOneWidget);
    await t.tap(find.byKey(const ValueKey('home-discovery-forYou')));
    await t.pump();
    expect(find.byType(HomeForYouCarousel), findsOneWidget);
    expect(
        t.widget<HomeForYouCarousel>(find.byType(HomeForYouCarousel)).loading,
        true);
    await t
        .ensureVisible(find.byKey(const ValueKey('home-discovery-watchlist')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('home-discovery-watchlist')));
    await t.pump();
    expect(f.trendingGate.isCompleted, false);
    expect(f.plansGate.isCompleted, false);
    expect(f.libraryReads, 0, reason: 'The Home preview needs no full library');
    final hydration = f.auth.ensureLibraryLoaded();
    await t.pump();
    expect(f.libraryReads, 1);
    final rail = find.byType(HomeSavedFilmRail);
    final initialHeight = t.getSize(rail).height;
    await capture('before');
    f.releaseLibrary();
    await t.pump();
    await hydration;
    // Explicit hydration replaces the preview. Its height must stay
    // fixed even when the native frame budget skips an animation sample.
    for (var i = 0;
        i < 20 && find.text('Your watchlist').evaluate().isEmpty;
        i++) {
      await t.pump(const Duration(milliseconds: 10));
    }
    await t.pump(const Duration(milliseconds: 80));
    final intermediateHeight = t.getSize(rail).height;
    await capture('intermediate');
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    final settledHeight = t.getSize(rail).height;
    expect(initialHeight, greaterThan(0));
    expect(intermediateHeight, initialHeight);
    expect(settledHeight, initialHeight);
    await capture('settled');
    expect(find.text('Alien'), findsWidgets);
    expect(f.trendingGate.isCompleted, false);
    f.releaseTrending();
    f.recommendationsGate!.complete();
    f.releasePlans();
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await t
        .ensureVisible(find.byKey(const ValueKey('home-discovery-trending')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('home-discovery-trending')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('home-discovery-forYou')));
    await t.pump();
    expect(find.byType(HomeForYouCarousel), findsOneWidget);
    expect(
        t.widget<HomeForYouCarousel>(find.byType(HomeForYouCarousel)).loading,
        false);
    expect(find.text('Couldn’t refresh all plans.'), findsNothing);
    expect(find.text('Some Home sections couldn’t refresh.'), findsNothing);
    // Returning to the retained Home never reinstates its startup overlay.
    f.router.go('/search');
    await t.pump(const Duration(milliseconds: 350));
    f.router.go('/');
    await t.pump(const Duration(milliseconds: 700));
    expect(find.byType(HomeStartupGate), findsOneWidget);
    expect(headerWordmark, findsOneWidget);
    expect(find.byType(StartupProjectionFrame), findsNothing);
    expect(t.takeException(), isNull);
    expect(f.requests.every((r) => r.method == 'GET'), true);
  } finally {
    if (!f.recommendationsGate!.isCompleted) {
      f.recommendationsGate!.complete();
    }
    await t.pumpWidget(const SizedBox());
    await f.dispose();
  }
}
