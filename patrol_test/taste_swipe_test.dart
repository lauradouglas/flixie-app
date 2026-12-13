import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import '../test/features/taste/support/taste_swipe_journey.dart';

Future<void> _capture(WidgetTester tester, String stage) async {
  if (!const bool.fromEnvironment('CAPTURE_TASTE_SWIPES')) return;
  // ignore: invalid_use_of_protected_member
  (tester.binding as LiveTestWidgetsFlutterBinding).setLabel('');
  await tester.pump();
  await tester.runAsync(() async {
    const captureRun = String.fromEnvironment('TASTE_CAPTURE_RUN');
    final dir =
        Directory('${Directory.systemTemp.path}/taste-swipes/$captureRun');
    await dir.create(recursive: true);
    final done = File('${dir.path}/$stage.done');
    if (await done.exists()) await done.delete();
    await File('${dir.path}/$stage.ready').writeAsString(stage);
    for (var i = 0; i < 150; i++) {
      if (await done.exists()) return;
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    throw StateError('Native capture was not acknowledged: $stage');
  });
}

void main() {
  patrolTest(
      'Private discovery swipes save and Undo safely before returning to picks',
      ($) => tasteSwipeJourney($.tester,
          scale: const bool.fromEnvironment('TASTE_LARGE_TEXT') ? 2 : 1,
          light: const bool.fromEnvironment('TASTE_LIGHT'),
          systemBack: const bool.fromEnvironment('TASTE_SYSTEM_BACK'),
          capture: (stage) => _capture($.tester, stage)));
}
