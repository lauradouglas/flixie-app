import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import '../test/features/flixie_picks/support/pick_collection_journey.dart';

Future<void> captureArticle(WidgetTester tester, String stage) async {
  if (!const bool.fromEnvironment('CAPTURE_ARTICLE_CHOICES')) return;
  // ignore: invalid_use_of_protected_member
  (tester.binding as LiveTestWidgetsFlutterBinding).setLabel('');
  await tester.pump();
  await tester.runAsync(() async {
    const run = String.fromEnvironment('ARTICLE_CAPTURE_RUN');
    final dir = Directory('${Directory.systemTemp.path}/article-choices/$run');
    await dir.create(recursive: true);
    final done = File('${dir.path}/$stage.done');
    if (await done.exists()) await done.delete();
    await File('${dir.path}/$stage.ready').writeAsString(stage);
    for (var i = 0; i < 150; i++) {
      if (await done.exists()) return;
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    throw StateError('Native article capture was not acknowledged: $stage');
  });
}

void main() {
  patrolTest(
      'Guest article choices survive account creation with explicit retry safe saves',
      ($) => pickCollectionJourney($.tester,
          scale: const bool.fromEnvironment('ARTICLE_LARGE_TEXT') ? 2 : 1,
          light: const bool.fromEnvironment('ARTICLE_LIGHT'),
          capture: (stage) => captureArticle($.tester, stage)));
}
