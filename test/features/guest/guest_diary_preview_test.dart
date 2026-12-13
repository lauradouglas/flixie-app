import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/guest/models/guest_diary_draft.dart';
import 'package:flixie_app/features/guest/presentation/widgets/guest_diary_preview.dart';

void main() {
  for (final width in [320.0, 390.0, 768.0]) {
    testWidgets(
        'paper preview preserves details and edit action at $width with large text',
        (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var edits = 0;
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!),
          home: Scaffold(
              body: SingleChildScrollView(
                  child: GuestDiaryPreview(
                      draft: const GuestDiaryDraft(
                          id: 'fixture',
                          movieId: 348,
                          title: 'Alien',
                          date: '2026-10-25',
                          rating: 9,
                          recommended: false,
                          note: 'A personal film-night note.'),
                      onEdit: () => edits++)))));
      expect(find.text('25 October 2026'), findsOneWidget);
      expect(find.text('Not recommended'), findsOneWidget);
      expect(find.text('9/10'), findsOneWidget);
      await tester.ensureVisible(find.text('Edit entry'));
      await tester.tap(find.text('Edit entry'));
      expect(edits, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
