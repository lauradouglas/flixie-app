import 'package:patrol/patrol.dart';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import '../test/features/watchlist/watch_history_navigation_test.dart'
    show watchHistoryNavigationJourney;

void main() {
  patrolTest('Watchlist and Watched retain search and title return', ($) async {
    await watchHistoryNavigationJourney($.tester,
        textScale: const bool.fromEnvironment('HISTORY_LARGE') ? 2 : 1,
        light: const bool.fromEnvironment('HISTORY_LIGHT'),
        capture: (stage) async {
      if (!const bool.fromEnvironment('CAPTURE_HISTORY')) return;
      await $.tester.runAsync(() async {
        const run = String.fromEnvironment('HISTORY_CAPTURE_RUN');
        final dir =
            Directory('${Directory.systemTemp.path}/watch-history/$run');
        await dir.create(recursive: true);
        final done = File('${dir.path}/$stage.done');
        await File('${dir.path}/$stage.ready').writeAsString(stage);
        for (var i = 0; i < 150; i++) {
          if (await done.exists()) return;
          await Future<void>.delayed(const Duration(milliseconds: 200));
        }
        throw StateError('Native history capture was not acknowledged: $stage');
      });
    });
  });
}
