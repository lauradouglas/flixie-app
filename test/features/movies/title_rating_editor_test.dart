import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/widgets/title_rating_editor.dart';

void main() {
  testWidgets('selects score and recommendation before saving', (tester) async {
    int? saved;
    String? recommendation;
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
            body: SingleChildScrollView(
                child: TitleRatingEditor(
          mediaTitle: 'Game of Thrones',
          subtitle: 'Your rating for the overall series',
          onSave: (score, value) async {
            saved = score;
            recommendation = value;
          },
        )))));
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    await tester.tap(find.text('8'));
    await tester.pump();
    for (var score = 1; score <= 8; score++) {
      expect(find.byKey(ValueKey('rating-star-$score')), findsOneWidget);
    }
    expect(find.text('9'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('rating-star-5')));
    await tester.pump();
    expect(find.byKey(const ValueKey('rating-star-5')), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    await tester.tap(find.text('8'));
    await tester.pump();
    await tester.tap(find.text('Yes'));
    await tester.pump();
    await tester.ensureVisible(find.text('Save rating'));
    await tester.tap(find.text('Save rating'));
    await tester.pumpAndSettle();
    expect(saved, 8);
    expect(recommendation, 'recommend');
    expect(tester.takeException(), isNull);
  });
}
