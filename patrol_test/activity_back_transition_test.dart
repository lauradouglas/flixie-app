import 'dart:io';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';

import '../test/features/social/support/activity_back_transition_journey.dart';

Future<void> _capture(WidgetTester tester, String stage) async {
  if (!const bool.fromEnvironment('CAPTURE_ACTIVITY_BACK')) return;
  // ignore: invalid_use_of_protected_member
  (tester.binding as LiveTestWidgetsFlutterBinding).setLabel('');
  await tester.pump();
  await tester.runAsync(() async {
    final directory = Directory('${Directory.systemTemp.path}/activity-back');
    await directory.create(recursive: true);
    final done = File('${directory.path}/$stage.done');
    if (await done.exists()) await done.delete();
    await File('${directory.path}/$stage.ready').writeAsString(stage);
    for (var i = 0; i < 100; i++) {
      if (await done.exists()) return;
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    throw StateError('Native capture was not acknowledged: $stage');
  });
}

void main() {
  for (final community in [true, false]) {
    patrolTest(
        '${community ? 'Community' : 'Friends'} post covers feed during cancelled and completed Back',
        ($) => activityBackTransitionJourney($.tester,
            community: community,
            theme: const bool.fromEnvironment('ACTIVITY_BACK_LIGHT')
                ? AppTheme.lightTheme
                : AppTheme.darkTheme,
            textScale:
                const bool.fromEnvironment('ACTIVITY_BACK_LARGE') ? 2 : 1,
            onStage: (stage) => _capture($.tester, stage)));
  }
}
