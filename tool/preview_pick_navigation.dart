// This debug-only target deliberately uses isolated, in-memory preferences.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../test/support/pick_navigation_fixture.dart';

/// Offline production-navigation preview. All people/plans and HTTP are fixtures.
Future<void> main() async {
  if (!kDebugMode) throw StateError('Navigation fixtures are debug-only.');
  WidgetsFlutterBinding.ensureInitialized();
  WidgetsBinding.instance.ensureSemantics();
  SharedPreferences.setMockInitialValues({});
  final fixture = PickNavigationFixture();
  await fixture.install();
  fixture.router.go('/social');
  runApp(Directionality(
      textDirection: TextDirection.ltr,
      child: Banner(
          message: 'LOCAL FIXTURE',
          location: BannerLocation.topEnd,
          child: fixture.app())));
}
