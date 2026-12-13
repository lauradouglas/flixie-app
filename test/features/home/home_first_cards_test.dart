import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/home_first_cards_journey.dart';

void main() {
  for (final size in [const Size(375, 812), const Size(1024, 1366)]) {
    testWidgets('first Home cards stay usable with held enrichment at $size',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await homeFirstCardsJourney(tester, textScale: size.width > 700 ? 2 : 1);
    });
  }
}
