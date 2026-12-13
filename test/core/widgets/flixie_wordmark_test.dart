import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';

void main() {
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    for (final brightness in Brightness.values) {
      testWidgets('headers reuse approved lettering: $platform / $brightness',
          (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          await tester.pumpWidget(MaterialApp(
              theme: ThemeData(platform: platform, brightness: brightness),
              home: Scaffold(appBar: AppBar(title: const FlixieWordmark()))));
          await tester.pumpAndSettle();

          final wordmark = find.byType(FlixieWordmark);
          expect(
              find.descendant(
                  of: wordmark, matching: find.byType(StartupWordmark)),
              findsOneWidget);
          expect(
              find.descendant(
                  of: wordmark,
                  matching: find.image(AssetImage(brightness == Brightness.dark
                      ? StartupWordmark.darkAsset
                      : StartupWordmark.lightAsset))),
              findsOneWidget);
          expect(find.descendant(of: wordmark, matching: find.byType(Text)),
              findsNothing,
              reason:
                  'Platform fonts must not replace approved logo lettering');
          expect(find.bySemanticsLabel('Flixie'), findsOneWidget);
          final size = tester.getSize(find.byType(StartupWordmark));
          expect(size.width, closeTo(24 * 2.8, .001));
          expect(size.width / size.height,
              closeTo(StartupWordmark.aspectRatio, .001));
          expect(tester.takeException(), isNull);
        } finally {
          semantics.dispose();
        }
      });
    }
  }

  testWidgets('white branding keeps approved dark artwork on a light theme',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: ThemeData.light(),
        home: const Scaffold(
            backgroundColor: Colors.black,
            body: FlixieWordmark(foregroundColor: Colors.white))));
    await tester.pumpAndSettle();
    expect(find.image(const AssetImage(StartupWordmark.darkAsset)),
        findsOneWidget);
    expect(find.byType(Text), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final (foreground, asset) in [
    (const Color(0xFFF5F7FA), StartupWordmark.darkAsset),
    (const Color(0xFF29272D), StartupWordmark.lightAsset),
  ]) {
    testWidgets('foreground override preserves approved lettering: $foreground',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(body: FlixieWordmark(foregroundColor: foreground))));
      await tester.pumpAndSettle();
      expect(find.image(AssetImage(asset)), findsOneWidget);
      expect(find.byType(Text), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
