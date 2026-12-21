import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import '../test/features/movies/advanced_search_screen_test.dart'
    show openSearch, pick, tapVisible;
import '../test/features/movies/support/advanced_search_fixture.dart';

Future<void> _capture(WidgetTester tester, String stage) async {
  if (!const bool.fromEnvironment('CAPTURE_ADVANCED_SEARCH')) return;
  // ignore: invalid_use_of_protected_member
  (tester.binding as LiveTestWidgetsFlutterBinding).setLabel('');
  await tester.pump();
  await tester.runAsync(() async {
    const run = String.fromEnvironment('ADVANCED_SEARCH_CAPTURE_RUN');
    final dir = Directory('${Directory.systemTemp.path}/advanced-search/$run');
    await dir.create(recursive: true);
    final done = File('${dir.path}/$stage.done');
    if (await done.exists()) await done.delete();
    await File('${dir.path}/$stage.ready').writeAsString(stage);
    for (var i = 0; i < 150; i++) {
      if (await done.exists()) return;
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    throw StateError('Native Search capture was not acknowledged: $stage');
  });
}

void main() {
  patrolTest(
      'Advanced Search finds shared films and TV and retains title navigation',
      ($) async {
    final tester = $.tester, fixture = AdvancedSearchFixture();
    await openSearch(tester, fixture,
        resize: false,
        scale: const bool.fromEnvironment('ADVANCED_SEARCH_LARGE') ? 2 : 1,
        light: const bool.fromEnvironment('ADVANCED_SEARCH_LIGHT'));
    await _capture(tester, '01-search');
    await tapVisible(tester, find.text('Advanced'));
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    await _capture(tester, '02-choose-people');
    await pick(tester, true, 'Robert', 'Robert Pattinson');
    await tapVisible(
        tester, find.byKey(const ValueKey('advanced-second-person')));
    await tester.enterText(
        find.byKey(const ValueKey('advanced-person-query')), 'Nolan');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Christopher Nolan').last);
    await tester.pumpAndSettle();
    await _capture(tester, '03-person-picker');
    await tapVisible(tester, find.text('Christopher Nolan').last);
    await _capture(tester, '04-selected-pair');
    await tapVisible(tester, find.text('Find shared titles'));
    expect(find.text('The Odyssey'), findsOneWidget);
    await _capture(tester, '05-shared-titles');
    await tapVisible(tester, find.text('Shows'));
    await tester.ensureVisible(find.text('Local TV collaboration'));
    await tester.pumpAndSettle();
    await _capture(tester, '06-shared-show');
    await tapVisible(tester, find.text('Local TV collaboration'));
    expect(find.text('Opened /shows/1'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1 shared show'), findsOneWidget);
    await pick(tester, false, 'Casey', 'Casey Runtime');
    expect(find.text('Alien'), findsOneWidget);
    await tapVisible(tester, find.text('Shows'));
    expect(find.text('No shared TV shows found'), findsOneWidget);
    await _capture(tester, '07-no-shared-shows');
    await tapVisible(tester, find.text('Show all shared titles'));
    expect(find.text('Alien'), findsOneWidget);
    expect(fixture.requests.every((r) => r.method == 'GET'), isTrue);
    expect(tester.takeException(), isNull);
  });
}
