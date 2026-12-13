// Debug-only, fictional transport and accounts; never distribute this target.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/watch_plans/presentation/pages/unified_watch_plans_page.dart';
import '../test/support/watchlist_auth.dart';
import '../test/support/unified_plan_fixture.dart';

void main() {
  if (!kDebugMode) throw StateError('Watch Plan fixtures are debug-only.');
  WidgetsFlutterBinding.ensureInitialized();
  WidgetsBinding.instance.ensureSemantics();
  SharedPreferences.setMockInitialValues({});
  final service =
      UnifiedPlanFixtureService(initial: unifiedPlanJson(images: true));
  final router = GoRouter(initialLocation: '/plans/example-plan', routes: [
    GoRoute(
        path: '/plans',
        builder: (_, __) => UnifiedWatchPlansPage(service: service)),
    GoRoute(
        path: '/plans/:id',
        builder: (_, s) => UnifiedWatchPlansPage(
            id: s.pathParameters['id'], service: service)),
  ]);
  runApp(ChangeNotifierProvider<AuthProvider>(
      create: (_) => TestAuth(),
      child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          routerConfig: router)));
}
