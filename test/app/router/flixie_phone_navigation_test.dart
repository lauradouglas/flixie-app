import 'package:flixie_app/app/router/ios_glass_navigation.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/context_sheet_capture.dart' show loadSheetFonts;

const _names = ['Home', 'Search', 'Watchlist', 'Social', 'Profile'];

Future<void> _show(
  WidgetTester tester, {
  required double width,
  required double scale,
  bool guest = false,
  bool bold = false,
  bool compact = false,
  EdgeInsets padding = EdgeInsets.zero,
}) async {
  var current = 0;
  await tester.pumpWidget(MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(
        bottomNavigationBar: Center(
            heightFactor: 1,
            child: SizedBox(
                width: width,
                child: MediaQuery(
                  data: MediaQueryData(
                      textScaler: TextScaler.linear(scale),
                      boldText: bold,
                      padding: padding,
                      viewPadding: padding),
                  child: StatefulBuilder(
                      builder: (context, setState) => IosGlassNavigation(
                            selectedIndex: current,
                            guest: guest,
                            unread: 3,
                            compact: compact,
                            onSelected: (i) => setState(() => current = i),
                          )),
                ))),
      )));
  await tester.pumpAndSettle();
}

void _expectOneLine(WidgetTester tester, String name) {
  final label = find.text(name);
  expect(label, findsOneWidget);
  final element = tester.element(label);
  final text = tester.widget<Text>(label);
  final size = MediaQuery.textScalerOf(element).scale(text.style!.fontSize!);
  expect(tester.getSize(label).height, lessThan(size * 2), reason: name);
}

void main() {
  setUpAll(loadSheetFonts);
  const platforms =
      TargetPlatformVariant({TargetPlatform.android, TargetPlatform.iOS});
  setUp(() {
    // Includes iPhones with the native glass host available.
    const channel = MethodChannel('flixie/glass-availability');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => true);
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
    });
  });

  testWidgets('Watchlist borrows space without moving icons when tapped',
      (t) async {
    for (final (width, scale, bold) in [
      (320.0, 1.0, false),
      (360.0, 1.25, false),
      (360.0, 1.3, true)
    ]) {
      await _show(t, width: width, scale: scale, bold: bold);
      expect(find.byType(UiKitView), findsNothing);
      final buttons = find.byType(InkWell);
      expect(buttons, findsNWidgets(5));
      expect(t.getSize(buttons.at(2)).width,
          greaterThan(t.getSize(buttons.first).width));
      List<Offset> iconPositions() =>
          [for (int i = 0; i < 5; i++) t.getCenter(find.byType(Icon).at(i))];
      final before = iconPositions();
      expect(before.map((point) => point.dy).toSet(), hasLength(1));
      for (final (index, name) in _names.indexed) {
        _expectOneLine(t, name);
        expect(t.getSize(buttons.at(index)).shortestSide,
            greaterThanOrEqualTo(48));
      }
      await t.tap(find.text('Watchlist'));
      await t.pumpAndSettle();
      expect(find.byIcon(Icons.bookmark), findsOneWidget);
      _expectOneLine(t, 'Watchlist');
      expect(iconPositions(), before);
      expect(
          find.bySemanticsLabel('Social, 3 unread messages'), findsOneWidget);
      expect(
          t
              .widgetList<Badge>(find.byType(Badge))
              .where((b) => b.isLabelVisible),
          hasLength(1));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    }
  }, variant: platforms);

  testWidgets(
      'large text keeps names accessible and long press previews without opening a tab',
      (t) async {
    await _show(t,
        width: 320,
        scale: 2,
        compact: true,
        padding: const EdgeInsets.only(bottom: 24));
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Watchlist'), findsNothing);
    expect(find.byType(Tooltip), findsNWidgets(5));
    final bookmark = find.bySemanticsLabel('Watchlist');
    expect(t.getSize(bookmark).shortestSide, greaterThanOrEqualTo(48));
    await t.longPress(bookmark);
    await t.pumpAndSettle();
    expect(find.text('Watchlist'), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_outline), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(find.text('Watchlist'), findsNothing);
    await t.tap(bookmark);
    await t.pumpAndSettle();
    expect(find.text('Home'), findsNothing);
    _expectOneLine(t, 'Watchlist');
    expect(t.getCenter(find.text('Watchlist')).dx,
        t.getCenter(find.byType(Scaffold)).dx);
    expect(t.getBottomLeft(find.text('Watchlist')).dy,
        lessThan(t.getSize(find.byType(Scaffold)).height - 24));
    expect(find.bySemanticsLabel('Social, 3 unread messages'), findsOneWidget);
    expect(t.takeException(), isNull);
  }, variant: platforms);

  testWidgets('guest tabs keep all three names when there is room', (t) async {
    await _show(t, width: 320, scale: 2, guest: true);
    for (final name in ['Home', 'Search', 'You']) {
      _expectOneLine(t, name);
    }
    await t.tap(find.text('You'));
    await t.pumpAndSettle();
    expect(
        t
            .widget<IosGlassNavigation>(find.byType(IosGlassNavigation))
            .selectedIndex,
        2);
    expect(find.bySemanticsLabel('Watchlist'), findsNothing);
  }, variant: platforms);

  testWidgets('wide phones keep equal tabs and landscape respects safe edges',
      (t) async {
    await _show(t,
        width: 800,
        scale: 1,
        padding: const EdgeInsets.symmetric(horizontal: 54));
    final buttons = find.byType(InkWell);
    final widths = [for (int i = 0; i < 5; i++) t.getSize(buttons.at(i)).width];
    for (final width in widths) {
      expect(width, closeTo(412 / 5, .01));
    }
    expect(t.getTopLeft(buttons.first).dx, greaterThanOrEqualTo(54));
    expect(t.getTopRight(buttons.last).dx, lessThanOrEqualTo(800 - 54));
  });
}
