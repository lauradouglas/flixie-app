import 'package:patrol/patrol.dart';

import '../test/features/settings/logout_navigation_test.dart'
    show exerciseSettingsLogout;

void main() {
  for (final deferred in [false, true]) {
    patrolTest(
        'Settings logout opens guest Home without Back (deferred: $deferred)',
        ($) =>
            exerciseSettingsLogout($.tester, deferredNativeLogout: deferred));
  }
  patrolTest(
      'late logout preserves an opened signup link',
      ($) => exerciseSettingsLogout($.tester,
          deferredNativeLogout: true, startSignupBeforeNativeCompletes: true));
  patrolTest(
      'Settings leaves when native auth reports logout after completion',
      ($) => exerciseSettingsLogout($.tester,
          deferredNativeLogout: false, authEventAfterCompletion: true));
}
