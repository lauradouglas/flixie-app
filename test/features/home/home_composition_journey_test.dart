import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/home_composition_journey.dart';

void main() {
  testWidgets('Home source tabs retain watchlist, film and picker navigation',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await runHomeCompositionJourney(t);
  });
}
