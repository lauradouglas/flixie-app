import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/whats_new/models/app_update.dart';
import 'package:flixie_app/features/whats_new/presentation/pages/whats_new_screen.dart';
import 'package:flixie_app/features/whats_new/presentation/widgets/update_highlights.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final size in [
    const Size(390, 844),
    const Size(320, 568),
    const Size(844, 390),
    const Size(834, 1194)
  ]) {
    testWidgets(
        'highlights swipe, open the right lesson and keep the selected card on $size',
        (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(MaterialApp(
          theme: size.width == 320 ? AppTheme.lightTheme : AppTheme.darkTheme,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(size.width == 390 ? 1 : 2),
                  disableAnimations: size.width == 320),
              child: child!),
          home: const WhatsNewScreen()));
      await t.pumpAndSettle();
      expect(find.text(UpdateHighlight.catchUp.title), findsOneWidget);
      expect(find.text('Other improvements'), findsNothing);
      expect(find.text(appUpdates.first.notes.first), findsNothing);
      final art = find.descendant(
          of: find.byType(UpdateHighlights), matching: find.byType(PageView));
      await t.drag(art, const Offset(-350, 0));
      await t.pumpAndSettle();
      expect(find.text(UpdateHighlight.log.title), findsOneWidget);
      final trailer = find.text('Watch trailer · 15s');
      await t.ensureVisible(trailer);
      await t.pumpAndSettle();
      await t.tap(trailer);
      await t.pumpAndSettle();
      expect(find.text('Rate & log'), findsWidgets);
      await t.tap(find.byType(CloseButton));
      await t.pumpAndSettle();
      expect(find.text(UpdateHighlight.log.title), findsOneWidget);
      for (final card in [
        UpdateHighlight.home,
        UpdateHighlight.friends,
        UpdateHighlight.plans,
        UpdateHighlight.speed
      ]) {
        final next = find.byTooltip('Next highlight');
        await t.ensureVisible(next);
        await t.pumpAndSettle();
        await t.tap(next);
        await t.pumpAndSettle();
        expect(find.text(card.title), findsOneWidget);
      }
      expect(find.textContaining('while Home refreshes'), findsOneWidget);
      expect(find.text('Other improvements'), findsNothing);
      await t.tap(find.byTooltip('Next highlight'));
      await t.pumpAndSettle();
      expect(find.text('Other improvements'), findsOneWidget);
      expect(find.byType(UpdateNotes), findsOneWidget);
      expect(art, findsNothing);
      expect(trailer, findsNothing);
      for (final note in appUpdates.first.notes) {
        expect(find.text(note), findsOneWidget);
      }
      expect(
          find
              .byType(IconButton)
              .evaluate()
              .map((e) => (e.widget as IconButton))
              .where((w) => w.tooltip == 'Next highlight')
              .single
              .onPressed,
          isNull);
      await t.ensureVisible(find.text('Other improvements'));
      await t.pumpAndSettle();
      await t.drag(find.text('Other improvements'), const Offset(205, 0));
      await t.pumpAndSettle();
      expect(find.text(UpdateHighlight.speed.title), findsOneWidget);
      await t.ensureVisible(find.byTooltip('Previous highlight'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Previous highlight'));
      await t.pumpAndSettle();
      expect(find.text(UpdateHighlight.plans.title), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
