import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/pick_collection_journey.dart';

void main() {
  testWidgets(
      'article guest signup cancellation and confirmed retry preserve choices',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pickCollectionJourney(tester);
  });
  testWidgets(
      'article choices remain usable on a small phone with doubled text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pickCollectionJourney(tester, scale: 2, light: true);
  });
  testWidgets('article choices reflow in short landscape at doubled text',
      (tester) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pickCollectionJourney(tester, scale: 2);
  });
}
