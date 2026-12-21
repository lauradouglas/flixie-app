import 'dart:io';

import 'package:flixie_app/features/movies/presentation/widgets/person_detail/person_biography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/app/router/content_text_selection_test.dart' show copyWord;
import '../test/support/cast_navigation_fixture.dart';

Future<void> _capture(WidgetTester tester, String stage) async {
  const run = String.fromEnvironment('TEXT_SELECTION_CAPTURE_RUN');
  if (run.isEmpty) return;
  // ignore: invalid_use_of_protected_member
  (tester.binding as LiveTestWidgetsFlutterBinding).setLabel('');
  await tester.pump();
  await tester.runAsync(() async {
    final dir = Directory('${Directory.systemTemp.path}/text-selection/$run');
    await dir.create(recursive: true);
    final done = File('${dir.path}/$stage.done');
    if (await done.exists()) await done.delete();
    await File('${dir.path}/$stage.ready').writeAsString(stage);
    for (var i = 0; i < 150; i++) {
      if (await done.exists()) return;
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    throw StateError('Native text selection capture was not acknowledged');
  });
}

void main() {
  patrolTest('long press copies names and paragraphs on a native page',
      ($) async {
    // Keep native fixture preferences separate from the installed app's data.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final tester = $.tester, fixture = CastNavigationFixture()..install();
    addTearDown(fixture.dispose);
    fixture.router.go('/people/42');
    await tester.pumpWidget(fixture.app(
        scale: const bool.fromEnvironment('TEXT_SELECTION_LARGE') ? 2 : 1,
        dark: !const bool.fromEnvironment('TEXT_SELECTION_LIGHT')));
    await tester.pumpAndSettle();
    await _capture(tester, '01-person');
    await copyWord(tester, find.text('Casey Fixture 42'), 'Casey',
        beforeCopy: () => _capture(tester, '02-name-copy-menu'));
    await tester.scrollUntilVisible(find.byType(PersonBiography), 250,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Read more'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Read more'));
    await tester.pumpAndSettle();
    expect(find.text('Show less'), findsOneWidget);
    final paragraph = find
        .descendant(
            of: find.byType(PersonBiography),
            matching: find.byWidgetPredicate((widget) =>
                widget is Text &&
                widget.data?.startsWith('A fictional actor') == true))
        .last;
    await tester.ensureVisible(paragraph);
    await tester.pumpAndSettle();
    await copyWord(tester, paragraph, 'fictional',
        beforeCopy: () => _capture(tester, '03-biography-copy-menu'));
    await _capture(tester, '04-copied');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
