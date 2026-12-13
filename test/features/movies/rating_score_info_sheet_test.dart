import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rating_score_info_sheet.dart';
void main() {
  for (final size in [const Size(320, 568), const Size(844, 390), const Size(1024, 900)]) {
    testWidgets('rating info reflows and dismisses at $size', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(
          textScaler: const TextScaler.linear(2)), child: child!),
        home: Scaffold(body: Builder(builder: (context) => TextButton(
          onPressed: () => showRatingScoreInfoSheet(context, isShow: false,
            usesFlixScore: true, hasScore: true), child: const Text('Open'))))));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Shown now'), findsOneWidget);
      expect(find.text('TMDB'), findsOneWidget);
      expect(find.text('FlixScore'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Got it'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(find.text('About this score'), findsNothing);
    });
  }
}
