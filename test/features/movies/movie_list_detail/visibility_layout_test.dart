import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_list_detail/movie_list_visibility_sheet.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(844, 390),
    const Size(1024, 1366)
  ]) {
    testWidgets(
        'visibility choices and Save remain reachable at $size with double text',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      String? saved;
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () => showFlixiePromptSheet<bool>(
                          context: context,
                          isDismissible: false,
                          builder: (_) => MovieListVisibilitySheet(
                              visibility: 'PRIVATE',
                              onSave: (value) async {
                                saved = value;
                                return true;
                              })),
                      child: const Text('Change visibility'))))));
      await tester.tap(find.text('Change visibility'));
      await tester.pumpAndSettle();
      for (final label in ['Private', 'Friends only', 'Public']) {
        await tester.ensureVisible(find.text(label));
        expect(find.text(label).hitTestable(), findsOneWidget);
      }
      await tester.tap(find.text('Public'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Save'));
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(saved, 'PUBLIC');
      expect(tester.takeException(), isNull);
    });
  }
}
