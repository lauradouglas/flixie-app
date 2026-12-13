import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../support/watchlist_opportunity_journey.dart';

void main() {
  for (final spec in [
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 2.0),
    (const Size(820, 1180), 1.0)
  ]) {
    testWidgets(
        'shortcut counts filter saved films and clear at ${spec.$1}/${spec.$2}',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = spec.$1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      // Scaling is supplied through the platform so the whole normal screen participates.
      tester.platformDispatcher.textScaleFactorTestValue = spec.$2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await watchlistOpportunityJourney(tester);
    });
  }
}
