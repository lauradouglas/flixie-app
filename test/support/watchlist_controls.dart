import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/filter_sheet.dart';

Future<void> tapWatchlistControl(WidgetTester tester, Finder target) async {
  await Scrollable.ensureVisible(tester.element(target), alignment: .5);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> watchlistOption(WidgetTester tester, String label) async {
  await tapWatchlistControl(tester, find.byTooltip('Watchlist options'));
  await tapWatchlistControl(tester, find.text(label).last);
}

Future<void> openWatchlistFilters(WidgetTester tester) async {
  final control = find.byTooltip('Sort and filter');
  if (control.evaluate().isEmpty) {
    final list = find
        .descendant(
            of: find.byKey(const ValueKey('watchlist-cards')),
            matching: find.byType(Scrollable))
        .first;
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(control, 120, scrollable: list);
  }
  await tapWatchlistControl(tester, control);
}

Future<void> chooseWatchlistFilter(WidgetTester tester, String text) =>
    tapWatchlistControl(
        tester,
        find
            .descendant(
                of: find.byType(WatchlistFilterSheet),
                matching: find.text(text))
            .first);
Future<void> applyWatchlistFilters(WidgetTester tester) => tapWatchlistControl(
    tester, find.byKey(const ValueKey('watchlist-apply-filters')));
Future<void> filterWatchlistBy(WidgetTester tester, String label) async {
  await openWatchlistFilters(tester);
  await chooseWatchlistFilter(tester, label);
  await applyWatchlistFilters(tester);
}
