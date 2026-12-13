import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/pick_for_us/widgets/pick_genre_sheet.dart';

void main() {
  testWidgets(
      'three selection limit, blend and reset keep count and rules accurate',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(body: PickGenreSheet(ids: [], match: 'any'))));
    for (final genre in ['Action', 'Adventure', 'Animation']) {
      await tester.tap(find.text(genre));
      await tester.pump();
    }
    expect(find.text('3 / 3'), findsOneWidget);
    final comedy = tester.widget<OutlinedButton>(find.ancestor(
        of: find.text('Comedy'), matching: find.byType(OutlinedButton)));
    expect(comedy.onPressed, isNull);
    await tester.ensureVisible(find.text('Try a romantic comedy'));
    await tester.tap(find.text('Try a romantic comedy'));
    await tester.pump();
    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.text('Comedy + Romance in the same film.'), findsOneWidget);
    await tester.tap(find.text('Reset'));
    await tester.pump();
    expect(find.text('0 / 3'), findsOneWidget);
    expect(find.text('Keep it open'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final size in [
    const Size(320, 640),
    const Size(844, 390),
    const Size(1024, 1366)
  ]) {
    testWidgets('genre sheet scrolls at $size and 2x text without overflow',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!),
          home: const Scaffold(
              body: PickGenreSheet(ids: [9648, 878], match: 'any'))));
      await tester.ensureVisible(find.text('Western'));
      await tester.pump();
      await tester.ensureVisible(find.text('Try a romantic comedy'));
      await tester.pump();
      expect(find.text('Apply 2 genres'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
