// Isolated native startup preview. Uses the production router and Home;
// all service requests and identity belong to fictional fixture state.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';
import '../test/features/home/support/startup_handoff_fixture.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final fixture = StartupHandoffFixture();
  await fixture.install(artworkServer: true);
  await warmStartupWordmarks();
  fixture.options.value = (
    light: const bool.fromEnvironment('STARTUP_LIGHT'),
    reduced: const bool.fromEnvironment('STARTUP_REDUCED'),
    scale: 1.0
  );
  runApp(fixture.app(projection: true));
  // Host-only controls are bound to loopback and never reach the real API.
  debugPrint('STARTUP_FIXTURE_PORT=${fixture.artworkPort}');
  const mode = String.fromEnvironment('STARTUP_MODE', defaultValue: 'slow');
  if (mode != 'manual') {
    Timer(const Duration(milliseconds: mode == 'fast' ? 400 : 1800),
        fixture.resolveSession);
    Timer(const Duration(milliseconds: mode == 'fast' ? 700 : 5500),
        fixture.releaseLibrary);
    Timer(const Duration(milliseconds: mode == 'fast' ? 800 : 7000),
        fixture.releaseTrending);
    Timer(const Duration(milliseconds: mode == 'fast' ? 1000 : 8000),
        fixture.releasePlans);
  }
}
