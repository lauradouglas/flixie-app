// Debug-only public-content fixture; never uses real accounts or a live API.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/cast_navigation_fixture.dart';

void main() {
  if (!kDebugMode) throw StateError('Text selection fixtures are debug-only.');
  WidgetsFlutterBinding.ensureInitialized();
  // Keep the preview independent of any real saved account or preferences.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  final fixture = CastNavigationFixture()..install();
  fixture.router.go('/people/42');
  runApp(fixture.app());
}
