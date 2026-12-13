import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/activity_back_transition_journey.dart';

void main() {
  for (final community in [true, false]) {
    for (final theme in [AppTheme.darkTheme, AppTheme.lightTheme]) {
      for (final size in [const Size(390, 844), const Size(1194, 834)]) {
        testWidgets(
            'activity back stays opaque: community $community, ${theme.brightness}, $size',
            (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          await activityBackTransitionJourney(tester,
              community: community,
              theme: theme,
              textScale: size.width > 1000 ? 2 : 1);
        });
      }
    }
  }
}
