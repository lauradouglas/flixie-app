// Debug preview for scripts/preview-watch-plan-journeys.cjs. No production authentication.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/data/regional_title_info_service.dart';
import 'package:flixie_app/features/movies/presentation/pages/movie_detail_screen.dart';
import 'package:flixie_app/features/watch_plans/presentation/pages/unified_watch_plans_page.dart';
import 'package:flixie_app/models/user.dart';
import '../test/support/watchlist_auth.dart';

const _origin = 'http://127.0.0.1:4213';

class _PreviewClient extends http.BaseClient {
  final _client = http.Client();
  String actor = 'maya';
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (request.url.origin != _origin) throw StateError('Local preview only.');
    request.followRedirects = false;
    request.headers['X-Preview-Actor'] = actor;
    return _client.send(request);
  }
}

class _Profile extends TestAuth {
  _Profile(this.person);
  final Map<String, dynamic> person;
  @override
  late final User dbUser = User(
      id: person['id'],
      username: person['username'],
      email: '',
      iconColorId: 0,
      darkMode: true,
      completedSetup: true,
      profileBadges: List<String>.from(person['profileBadges']),
      watchedMovies: const [],
      watchedShows: const [],
      movieWatchlist: const [],
      showWatchlist: const [],
      favoriteMovies: const [],
      favoriteShows: const [],
      favoritePeople: const [],
      favoriteGenres: const []);
}

Future<void> main() async {
  if (!kDebugMode || ApiClient.baseUrl != '$_origin/__plan_api') {
    throw StateError('Use the Watch Plans local server.');
  }
  WidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  final client = _PreviewClient();
  final response = await client.get(Uri.parse('$_origin/profiles'));
  final people =
      (jsonDecode(response.body) as List).cast<Map<String, dynamic>>();
  ApiClient.useClientForTesting(client);
  runApp(_Journeys(people, client));
}

class _Journeys extends StatefulWidget {
  const _Journeys(this.people, this.client);
  final List<Map<String, dynamic>> people;
  final _PreviewClient client;
  @override
  State<_Journeys> createState() => _JourneysState();
}

class _JourneysState extends State<_Journeys> {
  int current = 0;
  bool dark = true;
  late final GoRouter router = GoRouter(
      initialLocation: '/movies/348',
      routes: [
        GoRoute(path: '/', redirect: (_, __) => '/movies/348'),
        ShellRoute(
            builder: (context, s, child) => Scaffold(
                body: child,
                bottomNavigationBar: NavigationBar(
                    selectedIndex: s.uri.path.startsWith('/plans') ? 1 : 0,
                    onDestinationSelected: (i) async {
                      if (i == 0) {
                        context.go('/movies/348');
                        return;
                      }
                      if (i == 1) {
                        context.go('/plans');
                        return;
                      }
                      if (i == 3) {
                        setState(() => dark = !dark);
                        return;
                      }
                      final next = await showModalBottomSheet<int>(
                          context: context,
                          useRootNavigator: true,
                          useSafeArea: true,
                          isScrollControlled: true,
                          builder: (ctx) => ConstrainedBox(
                              constraints: BoxConstraints(
                                  maxHeight:
                                      MediaQuery.sizeOf(ctx).height * .78),
                              child: ListView(shrinkWrap: true, children: [
                                const ListTile(
                                    title: Text('Local preview accounts'),
                                    subtitle: Text(
                                        'Choose who you want to play. Only these fictional profiles can see the test plans.')),
                                for (var n = 0; n < widget.people.length; n++)
                                  ListTile(
                                      title: Text(widget.people[n]['username']),
                                      trailing: n == current
                                          ? const Icon(Icons.check)
                                          : null,
                                      onTap: () => Navigator.pop(ctx, n))
                              ])));
                      if (next == null || !mounted) return;
                      widget.client.actor = widget.people[next]['key'];
                      ApiClient.useClientForTesting(widget.client);
                      setState(() => current = next);
                      router.go('/plans');
                    },
                    destinations: [
                      const NavigationDestination(
                          icon: Icon(Icons.local_movies_outlined),
                          label: 'Alien'),
                      const NavigationDestination(
                          icon: Icon(Icons.calendar_month), label: 'Plans'),
                      NavigationDestination(
                          icon: const Icon(Icons.switch_account_outlined),
                          label: widget.people[current]['username']),
                      NavigationDestination(
                          icon: Icon(dark
                              ? Icons.light_mode_outlined
                              : Icons.dark_mode_outlined),
                          label: dark ? 'Light' : 'Dark'),
                    ])),
            routes: [
              GoRoute(
                  path: '/movies/:id',
                  builder: (_, s) =>
                      MovieDetailScreen(movieId: s.pathParameters['id']!)),
              GoRoute(
                  path: '/plans',
                  builder: (_, __) => const UnifiedWatchPlansPage()),
              GoRoute(
                  path: '/plans/:id',
                  builder: (_, s) =>
                      UnifiedWatchPlansPage(id: s.pathParameters['id'])),
            ])
      ],
      errorBuilder: (context, s) => Scaffold(
          appBar: AppBar(title: const Text('Local Watch Plans')),
          body: Center(
              child: FilledButton(
                  onPressed: () => context.go('/plans'),
                  child: const Text('Return to Watch Plans')))));
  @override
  void dispose() {
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
      key: ValueKey(current),
      providers: [
        ChangeNotifierProvider<AuthProvider>(
            create: (_) => _Profile(widget.people[current])),
        Provider<MovieService>(create: (_) => MovieService()),
        Provider<RegionalTitleInfoService>(
            create: (_) => const RegionalTitleInfoService())
      ],
      child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          routerConfig: router));
}
