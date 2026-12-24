import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'taste_swipe_mockup.dart';

const output = 'output/taste-swiping-2026-12-13';
Widget app(Widget child, {bool light = false, bool reduceMotion = false}) =>
    MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: reduceMotion),
            child: child!),
        home: child);
Future<void> prepare(WidgetTester tester, GlobalKey key) async {
  await tester.runAsync(() async {
    for (final asset in swipeMockAssets) {
      await precacheImage(AssetImage(asset), key.currentContext!);
    }
  });
  await tester.pumpAndSettle();
}

Future<void> capture(WidgetTester tester, GlobalKey key, String name,
    {double ratio = 2}) async {
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: ratio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$output/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void view(WidgetTester tester, Size size, {double scale = 1}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

void main() {
  setUpAll(() async {
    await Directory(output).create(recursive: true);
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });
  for (final spec in [
    ('ready', 0.0, false),
    ('swipe-right', 64.0, false),
    ('swipe-left', -64.0, false),
    ('complete', 0.0, true),
  ]) {
    testWidgets('render ${spec.$1}', (tester) async {
      view(tester, const Size(402, 874));
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
          key: key,
          child:
              app(TasteSwipeMockup(previewDrag: spec.$2, completed: spec.$3))));
      await prepare(tester, key);
      expect(tester.takeException(), isNull);
      await capture(tester, key, spec.$1);
    });
  }
  testWidgets('three swipe states board', (tester) async {
    view(tester, const Size(1366, 1080));
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: app(Scaffold(
          backgroundColor: const Color(0xFF0D0E16),
          body: Padding(
              padding: const EdgeInsets.fromLTRB(52, 28, 52, 22),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tune your picks, one film at a time.',
                        style: AppTheme.darkTheme.textTheme.headlineMedium),
                    const SizedBox(height: 7),
                    Text(
                        'Interested, not for you, or not sure. A tap works too.',
                        style: AppTheme.darkTheme.textTheme.bodyMedium
                            ?.copyWith(color: FlixieColors.light)),
                    const SizedBox(height: 25),
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final stage in [
                            ('Explore a film', 0.0),
                            ('Swipe right · Interested', 64.0),
                            ('Swipe left · Not for me', -64.0)
                          ]) ...[
                            if (stage.$2 != 0) const SizedBox(width: 28),
                            SizedBox(
                                width: 402,
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(stage.$1,
                                          style: AppTheme
                                              .darkTheme.textTheme.titleSmall
                                              ?.copyWith(
                                                  color: FlixieColors.light)),
                                      const SizedBox(height: 12),
                                      ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(24),
                                          child: SizedBox(
                                              width: 402,
                                              height: 874,
                                              child: MediaQuery(
                                                  data: const MediaQueryData(
                                                      size: Size(402, 874)),
                                                  child: TasteSwipeMockup(
                                                      previewDrag: stage.$2)))),
                                    ])),
                          ],
                        ]),
                    const Spacer(),
                    Text(
                        'Design preview · Sample films · No ratings, watches or account changes',
                        style: AppTheme.darkTheme.textTheme.labelMedium
                            ?.copyWith(color: FlixieColors.medium)),
                  ])),
        ))));
    await prepare(tester, key);
    expect(tester.takeException(), isNull);
    await capture(tester, key, 'swipe-board', ratio: 1.5);
  });
  for (final spec in [
    ('small-large-text', const Size(320, 568), 2.0, false),
    ('tablet', const Size(834, 1194), 1.0, false),
    ('landscape', const Size(844, 390), 1.5, false),
    ('light', const Size(402, 874), 1.0, true),
  ]) {
    testWidgets('responsive ${spec.$1}', (tester) async {
      view(tester, spec.$2, scale: spec.$3);
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
          key: key, child: app(const TasteSwipeMockup(), light: spec.$4)));
      await prepare(tester, key);
      expect(tester.takeException(), isNull);
      final compact = spec.$2.height < 700 || spec.$3 > 1.5;
      if (compact) {
        final film = find.byKey(const ValueKey('swipe-film'));
        await Scrollable.ensureVisible(tester.element(film), alignment: .02);
        await tester.pumpAndSettle();
        final bounds = tester.getRect(film);
        expect(bounds.top, greaterThanOrEqualTo(0));
        expect(bounds.bottom, lessThanOrEqualTo(spec.$2.height));
        await capture(tester, key, '${spec.$1}-film', ratio: 1.5);
        await tester.ensureVisible(find.byKey(const ValueKey('film-hook')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('film-hook')).hitTestable(),
            findsOneWidget);
        await capture(tester, key, '${spec.$1}-story', ratio: 1.5);
      }
      for (final action in ['interested', 'not-for-me', 'not-sure']) {
        final control = find.byKey(ValueKey(action));
        if (compact) {
          await tester.ensureVisible(control);
          await tester.pumpAndSettle();
        }
        expect(control.hitTestable(), findsOneWidget);
      }
      await capture(tester, key, spec.$1, ratio: 1.5);
    });
  }
  for (final reduceMotion in [false, true]) {
    testWidgets(
        'swipe, neutral skip, undo and cancelled drag; reduceMotion $reduceMotion',
        (tester) async {
      view(tester, const Size(402, 874));
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
          key: key,
          child: app(const TasteSwipeMockup(), reduceMotion: reduceMotion)));
      await prepare(tester, key);
      await tester.drag(
          find.byKey(const ValueKey('swipe-film')), const Offset(130, 0));
      await tester.pumpAndSettle();
      expect(find.text('Arrival'), findsOneWidget);
      expect(find.text('2 of 5'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('undo-swipe')));
      await tester.pumpAndSettle();
      expect(find.text('Aftersun'), findsOneWidget);
      await tester.drag(
          find.byKey(const ValueKey('swipe-film')), const Offset(32, 0));
      await tester.pumpAndSettle();
      expect(find.text('1 of 5'), findsOneWidget);
      await tester.drag(
          find.byKey(const ValueKey('swipe-film')), const Offset(-130, 0));
      await tester.pumpAndSettle();
      expect(find.text('Arrival'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('undo-swipe')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('not-sure')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();
      expect(find.text('No rush.'), findsOneWidget,
          reason: 'Neutral skip saves no preference');
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('tap choices match swipes and detail stays in the local preview',
      (tester) async {
    view(tester, const Size(402, 874));
    final key = GlobalKey();
    await tester.pumpWidget(
        RepaintBoundary(key: key, child: app(const TasteSwipeMockup())));
    await prepare(tester, key);
    await tester.tap(find.byKey(const ValueKey('film-info')));
    await tester.pumpAndSettle();
    expect(find.text('About this film'), findsOneWidget);
    final route = ModalRoute.of(tester.element(find.text('About this film')))!;
    expect((route as ModalBottomSheetRoute).useSafeArea, isTrue);
    await tester.tap(find.byTooltip('Close film details'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('interested')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('not-for-me')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    expect(find.text('2 reactions to help shape your next picks.'),
        findsOneWidget);
    expect(find.text('Aftersun'), findsOneWidget);
    expect(find.text('Arrival'), findsNothing,
        reason: 'Not for me is not added to interested examples');
    await tester.tap(find.text('Undo last reaction'));
    await tester.pumpAndSettle();
    expect(find.text('Arrival'), findsOneWidget);
    expect(find.text('2 of 5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
