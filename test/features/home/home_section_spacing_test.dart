import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_for_you_carousel.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_diary_card.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_discovery_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/find_tonights_film_section.dart';
import 'support/home_section_spacing_fixture.dart';

void main() {
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
  });
  for (final size in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(844, 390),
    const Size(834, 1194)
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'Home keeps adjacent sections close after paging $size/$scale',
          (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final f = await installHomeSectionSpacing(t, scale: scale);
        try {
          final all = find.text('All (10)');
          expect(all, findsOneWidget);
          expect(find.text('See all 10 shows'), findsNothing);
          final heading = find.text('Continue Watching');
          final title = t.getRect(heading);
          final action = t.getRect(all);
          if (size.width < 700 && scale == 2) {
            expect(action.top, greaterThanOrEqualTo(title.bottom));
            expect(
                t
                    .getRect(
                        find.byKey(const ValueKey('continue-watching-all')))
                    .right,
                closeTo(title.right, 1));
          } else {
            expect(action.right, greaterThan(title.right));
          }
          if (size.width >= 390 && scale == 1) {
            expect(action.center.dy, closeTo(title.center.dy, 1));
          }
          expect(
              t
                  .getSize(find.byKey(const ValueKey('continue-watching-all')))
                  .height,
              greaterThanOrEqualTo(44));
          final card = find.byKey(const ValueKey('continue-card-15621'));
          final diary = find.descendant(
              of: find.byType(HomeDiaryCard),
              matching: find.text('Your film diary'));
          expect(diary, findsOneWidget);
          expect(t.getRect(diary).top - t.getRect(card).bottom,
              inInclusiveRange(12, 32));
          final next = find.byTooltip('Next recommendation');
          await t.ensureVisible(next);
          await t.pumpAndSettle();
          await t.tap(next);
          await t.pumpAndSettle();
          final id = size.width >= 700 && scale == 1 ? 120467 : 666277;
          final selected = find.ancestor(
              of: find.byKey(ValueKey('home-pick-save-$id')),
              matching: find.byType(HomeForYouCard));
          final discovery = t.getRect(find.byType(HomeDiscoverySection));
          expect(t.getRect(selected).bottom, lessThanOrEqualTo(discovery.bottom));
          final journal = t.getRect(find.byType(HomeJournalShortcuts));
          expect(journal.top - discovery.bottom, inInclusiveRange(0, 32));
          expect(journal.height, greaterThanOrEqualTo(44));
          final gap = t.getRect(heading).top - journal.bottom;
          expect(gap, inInclusiveRange(0, 32),
              reason:
                  'The visible diary shortcut separates discovery from Continue Watching; adjacent blocks must not leave unexplained space.');
          await t.ensureVisible(all);
          await t.pumpAndSettle();
          await t.tap(all);
          await t.pumpAndSettle();
          final sheet = find.byType(BottomSheet);
          expect(sheet, findsOneWidget);
          await t.scrollUntilVisible(
              find.descendant(
                  of: sheet, matching: find.text('Fictional show 10')),
              240,
              scrollable: find
                  .descendant(of: sheet, matching: find.byType(Scrollable))
                  .last);
          expect(t.takeException(), isNull);
        } finally {
          await t.pumpWidget(const SizedBox());
          await f.dispose();
          await t.pump();
        }
      });
    }
  }
}
