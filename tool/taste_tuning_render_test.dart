import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'taste_tuning_mockup.dart';

const output = 'output/taste-tuning-2026-12-13-v2';

Future<void> prepare(WidgetTester tester, GlobalKey key) async {
  await tester.runAsync(() async {
    for (final asset in tasteMockAssets) {
      await precacheImage(AssetImage(asset), key.currentContext!);
    }
  });
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester, GlobalKey key, String name,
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

Widget app(Widget child, {bool light = false}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
      home: child,
    );
Widget board({required bool comparisonOnly}) {
  final screens = [
    if (!comparisonOnly) (TasteMockStage.entry, 0, 'From For You'),
    (TasteMockStage.choice, 0, 'Films you’ve seen'),
    (TasteMockStage.choice, 1, 'Films to discover'),
    if (!comparisonOnly) (TasteMockStage.complete, 0, 'Back to your picks'),
  ];
  return Scaffold(
      backgroundColor: const Color(0xFF0D0E16),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(36, 24, 36, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('What you love. What catches your eye.',
              style: AppTheme.darkTheme.textTheme.headlineMedium),
          const SizedBox(height: 7),
          Text('Tune your picks with familiar films and new discoveries.',
              style: AppTheme.darkTheme.textTheme.bodyMedium
                  ?.copyWith(color: FlixieColors.light)),
          const SizedBox(height: 24),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < screens.length; i++) ...[
              if (i > 0) const SizedBox(width: 24),
              SizedBox(
                  width: 402,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(screens[i].$3,
                            style: AppTheme.darkTheme.textTheme.titleSmall
                                ?.copyWith(color: FlixieColors.light)),
                        const SizedBox(height: 12),
                        ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: SizedBox(
                                width: 402,
                                height: 874,
                                child: MediaQuery(
                                    data: const MediaQueryData(
                                        size: Size(402, 874)),
                                    child: TasteTuningMockup(
                                        initialStage: screens[i].$1,
                                        initialQuestion: screens[i].$2)))),
                      ])),
            ],
          ]),
          const Spacer(),
          Text(
              'Design preview · Sample choices · No ratings or watches are created',
              style: AppTheme.darkTheme.textTheme.labelMedium
                  ?.copyWith(color: FlixieColors.medium)),
        ]),
      ));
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
  for (final view in [
    ('entry', TasteMockStage.entry, 0),
    ('enjoyment', TasteMockStage.choice, 0),
    ('interest', TasteMockStage.choice, 1),
    ('complete', TasteMockStage.complete, 0),
  ]) {
    testWidgets('capture ${view.$1}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(402, 874);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
          key: key,
          child: app(TasteTuningMockup(
              initialStage: view.$2, initialQuestion: view.$3))));
      await prepare(tester, key);
      expect(tester.takeException(), isNull);
      if (view.$1 == 'interest') {
        expect(find.text('Which would you\nrather watch?'), findsOneWidget);
        expect(find.text('Both look good'), findsOneWidget);
        expect(find.text('Haven’t seen both? Skip this pair'), findsNothing);
      }
      await save(tester, key, view.$1);
    });
  }
  for (final comparisonOnly in [true, false]) {
    testWidgets('capture ${comparisonOnly ? 'comparison' : 'flow'} board',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(comparisonOnly ? 900 : 1752, 1080);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
          key: key, child: app(board(comparisonOnly: comparisonOnly))));
      await prepare(tester, key);
      expect(tester.takeException(), isNull);
      await save(
          tester, key, comparisonOnly ? 'comparison-board' : 'flow-board',
          ratio: 1.5);
    });
  }
  for (final question in [0, 1]) {
    for (final spec in [
      ('small-large-text', const Size(320, 568), 2.0, false),
      ('tablet', const Size(834, 1194), 1.0, false),
      ('landscape', const Size(844, 390), 1.5, false),
      ('light', const Size(402, 874), 1.0, true),
    ]) {
      testWidgets('responsive ${spec.$1} question $question', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = spec.$2;
        tester.platformDispatcher.textScaleFactorTestValue = spec.$3;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final key = GlobalKey();
        await tester.pumpWidget(RepaintBoundary(
            key: key,
            child: app(
                TasteTuningMockup(
                    initialStage: TasteMockStage.choice,
                    initialQuestion: question),
                light: spec.$4)));
        await prepare(tester, key);
        expect(tester.takeException(), isNull);
        await save(tester, key,
            '${spec.$1}-${question == 0 ? 'enjoyment' : 'interest'}',
            ratio: 1.5);
        await tester.ensureVisible(find.byKey(const ValueKey('skip-pair')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('skip-pair')).hitTestable(),
            findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets(
      'enjoyment and new-interest choices retain separate meanings with undo',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(402, 874);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
        key: key,
        child:
            app(const TasteTuningMockup(initialStage: TasteMockStage.choice))));
    await prepare(tester, key);
    await tester.tap(find.byKey(const ValueKey('left-choice')));
    await tester.pumpAndSettle();
    expect(find.text('Which would you\nrather watch?'), findsOneWidget);
    expect(find.text('Both look good'), findsOneWidget);
    expect(find.text('Liked both'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('left-choice')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 5'), findsOneWidget);
    await tester.ensureVisible(find.text('Both look good'));
    await tester.tap(find.text('Both look good'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    expect(find.text('1 film preference · 1 new interest'), findsOneWidget);
    expect(find.text('Aftersun'), findsOneWidget);
    expect(find.text('Get Out'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('skip never saves a preference or implies a watch',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(402, 874);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final key = GlobalKey();
    await tester.pumpWidget(
        RepaintBoundary(key: key, child: app(const TasteTuningMockup())));
    await prepare(tester, key);
    await tester.ensureVisible(find.byKey(const ValueKey('start-tuning')));
    await tester.tap(find.byKey(const ValueKey('start-tuning')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('skip-pair')));
    await tester.tap(find.byKey(const ValueKey('skip-pair')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    expect(find.text('No rush.'), findsOneWidget);
    await tester.tap(find.text('See my picks'));
    await tester.pumpAndSettle();
    expect(find.text('A little inspiration'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
