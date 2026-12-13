// Full app with the isolated fictional return-journey account.
// scripts/run-local.sh -t tool/run_return_journey_local.dart -d <simulator>
import 'package:flutter/foundation.dart';
import 'package:flixie_app/main.dart' as app;
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/firebase_environment.dart';

Future<void> main() async {
  if (!kDebugMode ||
      !FirebaseEnvironment.useEmulators ||
      !{'localhost', '127.0.0.1'}.contains(Uri.parse(ApiClient.baseUrl).host)) {
    throw StateError('This preview requires localhost and Firebase emulators.');
  }
  await app.main();
  await FirebaseEnvironment.auth.signInWithEmailAndPassword(
      email: 'dev_return_journey@example.invalid', password: 'FlixieLocal1!');
}
