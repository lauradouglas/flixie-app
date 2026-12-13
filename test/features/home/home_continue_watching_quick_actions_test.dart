import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'support/home_episode_quick_actions_journey.dart';

void main() {
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
  });
  testWidgets('lower Home rail uses next, catch-up and Undo actions',
      (t) => runHomeEpisodeQuickActionsJourney(t, lowerSection: true));
  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(844, 390),
    const Size(1024, 1366)
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'next, catch up five and Undo fit $size at $scale',
          (t) =>
              runHomeEpisodeQuickActionsJourney(t, size: size, scale: scale));
    }
  }
}
