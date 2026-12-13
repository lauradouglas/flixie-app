import 'dart:ui' show Size;
import 'package:flutter_test/flutter_test.dart';
import '../../support/startup_handoff_journey.dart';

void main() {
  testWidgets('startup dots, bounded cover and held-data Home handoff',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await startupHandoffJourney(t);
  });
}
