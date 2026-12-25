import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'support/context_sheet_capture.dart' show loadSheetFonts;
import 'support/navigation_structure_fixture.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'support/watchlist_auth.dart';

void main() {
  // Layout depends on real glyph widths. Flutter's square test font makes
  // the five labels wider than the maximum phone capsule even at 100%.
  setUpAll(loadSheetFonts);
  for (final size in [
    const Size(320, 568),
    const Size(402, 874),
    const Size(844, 390),
    const Size(1194, 834)
  ]) {
    testWidgets('labelled destinations stay usable with doubled text at $size',
        (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final router = navigationStructureFixture();
      final auth = TestAuth();
      addTearDown(router.dispose);
      addTearDown(auth.dispose);
      await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: MaterialApp.router(
              routerConfig: router,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: const TextScaler.linear(2)),
                  child: child!))));
      await t.pumpAndSettle();
      final control = size.width >= 1000
          ? find.byKey(const ValueKey('tablet-nav-watchlist'))
          : find.bySemanticsLabel('Watchlist');
      await t.ensureVisible(control);
      await t.pumpAndSettle();
      await t.tap(control);
      await t.pumpAndSettle();
      expect(find.text('Screen /watchlist'), findsOneWidget);
      if (size.width < 1000) {
        final bar = t
            .widget<Scaffold>(find.byType(Scaffold).first)
            .bottomNavigationBar!;
        expect(t.getSize(find.byWidget(bar)).height, lessThan(120),
            reason: 'Enlarged navigation must leave room for the page');
      }
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
      'pages extend behind the bar and final content clears it on every phone tab',
      (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final router = navigationStructureFixture(honorBottomInset: false);
    final auth = TestAuth();
    addTearDown(router.dispose);
    addTearDown(auth.dispose);
    await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth, child: MaterialApp.router(routerConfig: router)));
    await t.pumpAndSettle();
    for (final label in ['Home', 'Search', 'Watchlist', 'Social', 'Profile']) {
      await t.tap(find.bySemanticsLabel(label));
      await t.pumpAndSettle();
      await t.drag(find.byType(ListView), const Offset(0, -5000));
      await t.pumpAndSettle();
      final last = find.widgetWithText(ListTile, 'Film 49');
      final bar =
          t.widget<Scaffold>(find.byType(Scaffold).first).bottomNavigationBar!;
      expect(t.getBottomLeft(find.byType(ListView)).dy,
          greaterThan(t.getTopLeft(find.byWidget(bar)).dy),
          reason: 'The page viewport must continue behind the glass');
      expect(t.getBottomLeft(last).dy,
          lessThanOrEqualTo(t.getTopLeft(find.byWidget(bar)).dy),
          reason: '$label must show the complete final item above navigation');
      expect(t.takeException(), isNull);
    }
    await t.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets(
      'active nav taps scroll and refresh each tab without refreshing inactive tabs',
      (t) async {
    final refreshed = <String>[];
    final router = navigationStructureFixture(onRefresh: (path) async {
      refreshed.add(path);
    });
    addTearDown(router.dispose);
    final auth = TestAuth();
    addTearDown(auth.dispose);
    await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp.router(
            theme: AppTheme.darkTheme, routerConfig: router)));
    await t.pumpAndSettle();
    final labels = ['Home', 'Search', 'Watchlist', 'Social', 'Profile'];
    final paths = ['/', '/search', '/watchlist', '/social', '/profile'];
    for (final label in labels) {
      expect(find.text(label), findsOneWidget);
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    expect(find.byIcon(Icons.search), findsOneWidget);
    expect(find.byIcon(Icons.explore_outlined), findsNothing);
    for (var i = 0; i < labels.length; i++) {
      if (i > 0) {
        await t.tap(find.bySemanticsLabel(labels[i]));
        await t.pumpAndSettle();
        expect(refreshed.length, i,
            reason: 'Switching tabs must retain state without refreshing');
      }
      await t.enterText(find.byType(TextField), 'Alien');
      t.testTextInput.hide();
      await t.drag(find.byType(ListView), const Offset(0, -600));
      await t.pumpAndSettle();
      final position =
          t.state<ScrollableState>(find.byType(Scrollable).last).position;
      expect(position.pixels, greaterThan(0));
      await t.tap(find.bySemanticsLabel(labels[i]));
      await t.pumpAndSettle();
      expect(position.pixels, 0);
      expect(refreshed, paths.take(i + 1).toList());
      expect(find.text('Alien'), findsOneWidget);
    }
  });

  testWidgets('tab switches and detail returns retain query and scroll',
      (t) async {
    final router = navigationStructureFixture();
    addTearDown(router.dispose);
    final auth = TestAuth();
    addTearDown(auth.dispose);
    await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth, child: MaterialApp.router(routerConfig: router)));
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel('Search'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Alien');
    t.testTextInput.hide();
    await t.drag(find.byType(ListView), const Offset(0, -650));
    await t.pumpAndSettle();
    final offset =
        t.state<ScrollableState>(find.byType(Scrollable).last).position.pixels;
    await t.tap(find.bySemanticsLabel('Watchlist'));
    await t.pumpAndSettle();
    expect(find.text('Screen /watchlist'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Social'));
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel('Search'));
    await t.pumpAndSettle();
    expect(find.text('Alien'), findsOneWidget);
    expect(
        t.state<ScrollableState>(find.byType(Scrollable).last).position.pixels,
        offset);
    await t.tap(find.byType(ListTile).hitTestable().first);
    await t.pumpAndSettle();
    expect(find.text('Film detail'), findsOneWidget);
    await t.tap(find.text('Return to results'));
    await t.pumpAndSettle();
    expect(find.text('Alien'), findsOneWidget);
    expect(
        t.state<ScrollableState>(find.byType(Scrollable).last).position.pixels,
        offset);
    expect(t.takeException(), isNull);
  });
}
