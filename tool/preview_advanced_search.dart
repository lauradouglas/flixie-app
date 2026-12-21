// Debug-only local catalogue fixture. No real account or API requests.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/presentation/pages/advanced_search_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/search_screen.dart';
import '../test/support/watchlist_auth.dart';
import '../test/features/movies/support/advanced_search_fixture.dart';

class _PreviewAuth extends TestAuth {
  @override
  int get unreadNotificationCount => 0;
}

void main() {
  if (!kDebugMode) throw StateError('Local Search fixtures are debug-only.');
  WidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  final fixture = AdvancedSearchFixture();
  ApiClient.useClientForTesting(fixture.client);
  final router = GoRouter(initialLocation: '/search', routes: [
    GoRoute(path: '/search', builder: (_, __) => const SearchScreen()),
    GoRoute(
        path: '/search/advanced',
        builder: (_, __) => const AdvancedSearchScreen()),
    for (final kind in ['movies', 'shows'])
      GoRoute(
          path: '/$kind/:id',
          builder: (_, state) => Scaffold(
              appBar: AppBar(title: const Text('Local title fixture')),
              body: Center(child: Text('Opened ${state.uri.path}')))),
  ]);
  runApp(ChangeNotifierProvider<AuthProvider>(
      create: (_) => _PreviewAuth(),
      child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          builder: (context, child) =>
              ColoredBox(color: context.colors.background, child: child!),
          routerConfig: router)));
}
