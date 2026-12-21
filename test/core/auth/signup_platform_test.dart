import 'package:flixie_app/core/auth/signup_platform.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('browser registrations stay web on every device', () {
    for (final target in TargetPlatform.values) {
      expect(signupPlatformFor(isWeb: true, targetPlatform: target),
          SignupPlatform.web);
    }
  });

  test('native registrations distinguish iOS and Android', () {
    expect(signupPlatformFor(isWeb: false, targetPlatform: TargetPlatform.iOS),
        SignupPlatform.ios);
    expect(
        signupPlatformFor(isWeb: false, targetPlatform: TargetPlatform.android),
        SignupPlatform.android);
    for (final target in [
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
      TargetPlatform.fuchsia,
    ]) {
      expect(signupPlatformFor(isWeb: false, targetPlatform: target),
          SignupPlatform.unknown);
    }
  });
}
