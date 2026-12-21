// Offline preview of the real navigation shell. All route data is fictional.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import '../test/support/watchlist_auth.dart';

Future<void> main() async {
  if (!kDebugMode) throw StateError('Navigation previews are debug-only.');
  WidgetsFlutterBinding.ensureInitialized();
  WidgetsBinding.instance.ensureSemantics();
  SharedPreferences.setMockInitialValues({});
  final router = GoRouter(routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, __, shell) => MainNavigationShell(navigationShell: shell),
      branches: [
        for (final (path, label) in [
          ('/', 'Home'),
          ('/search', 'Search'),
          ('/watchlist', 'Watchlist'),
          ('/social', 'Social'),
          ('/profile', 'Profile'),
        ])
          StatefulShellBranch(routes: [
            GoRoute(
                path: path,
                builder: (_, __) => _PreviewDestination(label: label)),
          ]),
      ],
    ),
  ]);
  runApp(ChangeNotifierProvider<AuthProvider>(
    create: (_) => TestAuth(),
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      routerConfig: router,
    ),
  ));
}

class _PreviewDestination extends StatefulWidget {
  const _PreviewDestination({required this.label});
  final String label;

  @override
  State<_PreviewDestination> createState() => _PreviewDestinationState();
}

class _PreviewDestinationState extends State<_PreviewDestination> {
  bool _triedPair = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.colors.background,
        appBar: AppBar(title: Text(widget.label)),
        body: SafeArea(
          top: false,
          child: ListView(padding: const EdgeInsets.all(20), children: [
            Text('Solid neutral navigation',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 10),
            const Text(
                'Local preview of the shared navigation and secondary button colours.'),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: () => setState(() => _triedPair = !_triedPair),
                child: Text(_triedPair ? 'Pair selected' : 'Try this pair'),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Preview titles'),
            for (final title in ['The Odyssey', 'Tenet', 'Alien', 'Spider-Man'])
              ListTile(title: Text(title)),
            const SizedBox(height: 20),
            const Text('Navigation changes screens; nothing is saved.'),
          ]),
        ),
      );
}
