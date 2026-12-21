import 'package:flutter/foundation.dart';

/// Where the account is created, independent of its sign-in provider.
enum SignupPlatform { web, ios, android, unknown }

SignupPlatform get currentSignupPlatform => signupPlatformFor(
      isWeb: kIsWeb,
      targetPlatform: defaultTargetPlatform,
    );

SignupPlatform signupPlatformFor({
  required bool isWeb,
  required TargetPlatform targetPlatform,
}) {
  if (isWeb) return SignupPlatform.web;
  return switch (targetPlatform) {
    TargetPlatform.iOS => SignupPlatform.ios,
    TargetPlatform.android => SignupPlatform.android,
    _ => SignupPlatform.unknown,
  };
}
