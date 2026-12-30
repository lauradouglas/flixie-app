// Debug-only local catalogue fixture. No real account or API requests.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/testing.dart';
import 'package:flixie_app/features/movies/data/search_history_store.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/guest_watchlist_page.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/presentation/pages/advanced_search_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/search_screen.dart';
import '../test/features/movies/support/advanced_search_fixture.dart';

class _PreviewAuth extends ChangeNotifier implements AuthProvider {
  @override
  User? get dbUser => null;
  @override
  dynamic noSuchMethod(Invocation call) => null;
  @override
  int get unreadNotificationCount => 0;
}

void main() {
  if (!kDebugMode) throw StateError('Local Search fixtures are debug-only.');
  WidgetsFlutterBinding.ensureInitialized();
  const titles = [
    {
      'id': 348,
      'media_type': 'movie',
      'title': 'Alien',
      'releaseDate': '1979-05-25',
      'voteAverage': 8.2
    },
    {
      'id': 2,
      'media_type': 'movie',
      'title': 'The Odyssey',
      'releaseDate': '2026-07-17'
    },
    {
      'id': 3,
      'media_type': 'tv',
      'name': 'Severance',
      'firstAirDate': '2022-02-18',
      'voteAverage': 8.4
    },
    {
      'id': 4,
      'media_type': 'movie',
      'title': 'Interstellar',
      'releaseDate': '2014-11-07',
      'voteAverage': 8.5
    },
    {
      'id': 5,
      'media_type': 'movie',
      'title': 'Obsession',
      'releaseDate': '2026-05-15'
    },
  ];
  SharedPreferences.setMockInitialValues({
    SearchHistoryStore.key: <String>[
      'The Odyssey',
      'Christopher Nolan',
      'Severance',
      'Alien'
    ],
    SearchHistoryStore.detailsKey: jsonEncode({
      'The Odyssey': {
        'mode': 'all',
        'kind': 'movie',
        'description': 'Film · 2026'
      },
      'Christopher Nolan': {
        'mode': 'all',
        'kind': 'person',
        'description': 'Director'
      },
      'Severance': {
        'mode': 'all',
        'kind': 'tv',
        'description': 'TV show · 2022'
      },
      'Alien': {'mode': 'all', 'kind': 'movie', 'description': 'Film · 1979'},
    }),
    'guest_watchlist_explained_v1': true,
  });
  final fixture = AdvancedSearchFixture();
  ApiClient.useClientForTesting(MockClient((r) async {
    final q = r.url.queryParameters['value']?.toLowerCase() ?? '';
    final type = r.url.queryParameters['type'] ?? 'all';
    final catalogue = [...titles, ...AdvancedSearchFixture.people];
    final results = switch (r.url.path) {
      '/search' => catalogue
          .where((row) =>
              (type == 'all' || type == row['media_type']) &&
              (row['name'] ?? row['title'])
                  .toString()
                  .toLowerCase()
                  .contains(q))
          .toList(),
      '/search/company' => [
          {'id': 33, 'name': 'Local Studio'}
        ],
      '/search/company/33/movies' =>
        titles.where((row) => row['media_type'] == 'movie').toList(),
      _ => null,
    };
    if (results == null || r.method != 'GET') return fixture.handle(r);
    return fixture.response({
      'page': 1,
      'totalPages': 1,
      'totalResults': results.length,
      'results': results
    });
  }));
  final router = GoRouter(initialLocation: '/search', routes: [
    GoRoute(path: '/search', builder: (_, __) => const SearchScreen()),
    GoRoute(
        path: '/search/advanced',
        builder: (_, __) => const AdvancedSearchScreen()),
    GoRoute(
        path: '/guest-watchlist',
        builder: (_, __) => const GuestWatchlistPage()),
    for (final kind in ['movies', 'shows', 'people'])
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
