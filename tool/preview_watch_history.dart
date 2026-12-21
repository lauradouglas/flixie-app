// Debug-only, isolated transport and preferences; no real-account API calls.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../test/support/watch_history_navigation_fixture.dart';

Future<void> main() async {
  if (!kDebugMode) throw StateError('History fixtures are debug-only.');
  WidgetsFlutterBinding.ensureInitialized();
  WidgetsBinding.instance.ensureSemantics();
  final fixture = WatchHistoryNavigationFixture(showUnratedExample: true);
  await fixture.install();
  fixture.router.go('/watchlist');
  runApp(Directionality(
      textDirection: TextDirection.ltr,
      child: Banner(
          message: 'LOCAL FIXTURE',
          location: BannerLocation.topEnd,
          child: fixture.app())));
}
