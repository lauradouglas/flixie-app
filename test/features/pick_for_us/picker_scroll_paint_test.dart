import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/pick_for_us/pick_for_us_screen.dart';
import '../../pick_for_us_test.dart' show FakePickService;

void main() {
  testWidgets(
      'scrolling summary past header clips its background with its text',
      (tester) async {
    const boundaryKey = ValueKey('picker-paint');
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: RepaintBoundary(
            key: boundaryKey,
            child: PickForUsScreen(
                userId: 'fixture', service: FakePickService()))));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    final headerBottom = tester.getRect(find.byType(AppBar)).bottom;
    Future<List<int>> sampleHeader() async => (await tester.runAsync(() async {
          final boundary = tester
              .renderObject<RenderRepaintBoundary>(find.byKey(boundaryKey));
          final image = await boundary.toImage(pixelRatio: 1);
          final bytes =
              (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
          final offset = ((headerBottom - 8).floor() * image.width + 100) * 4;
          final pixel = bytes.buffer
              .asUint8List(bytes.offsetInBytes + offset, 4)
              .toList();
          image.dispose();
          return pixel;
        }))!;

    final initial = await sampleHeader();
    final summaryTop = tester.getRect(find.text('Any mood · Any genre')).top;
    await tester.drag(find.byType(ListView).first,
        Offset(0, -(summaryTop - headerBottom + 30)));
    await tester.pumpAndSettle();
    expect(await sampleHeader(), initial);
    expect(tester.takeException(), isNull);
  });
}
