// Debug-only, offline fixtures. No Firebase identity or real API is used.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/favorite_movie.dart';
import 'package:flixie_app/features/profile/presentation/widgets/favourite_ranking_sheet.dart';
import '../test/support/cast_navigation_fixture.dart';
import '../patrol_test/support/fixture_app.dart';
import '../patrol_test/support/movie_list_detail_fixture.dart';

/// FEEDBACK_SURFACE=cast (default), films, shows or members.
Future<void> main() async {
  if (!kDebugMode) throw StateError('Feedback fixtures are debug-only.');
  WidgetsFlutterBinding.ensureInitialized();
  WidgetsBinding.instance.ensureSemantics();
  SharedPreferences.setMockInitialValues({});
  const surface =
      String.fromEnvironment('FEEDBACK_SURFACE', defaultValue: 'cast');
  final scale = double.parse(
      const String.fromEnvironment('FEEDBACK_SCALE', defaultValue: '1'));
  const dark = bool.fromEnvironment('FEEDBACK_DARK', defaultValue: true);
  if (surface == 'members') {
    final fixture = MovieListDetailFixture();
    ApiClient.useClientForTesting(fixture.client);
    runApp(movieListFixtureApp(ListDetailAuth(), movieListFixtureRouter(),
        textScale: scale));
    return;
  }
  if (surface == 'cast') {
    final fixture = CastNavigationFixture()..install();
    fixture.router.go('/shows/101/cast');
    runApp(fixture.app(scale: scale, dark: dark));
    return;
  }
  final auth = FixtureAuth(count: 3);
  const films = ['Alien', 'The Odyssey', 'Spider-Man'];
  const shows = ['Alien: Earth', 'Severance', 'The Last of Us'];
  auth.updateUserList(
    favoriteMovies: [
      for (var i = 0; i < films.length; i++)
        FavoriteMovie.fromJson({
          ...auth.dbUser.favoriteMovies![i].toJson(),
          'movie': {'id': i + 1, 'title': films[i]},
        }),
    ],
    favoriteShows: [
      for (var i = 0; i < shows.length; i++)
        {
          ...auth.dbUser.favoriteShows![i] as Map,
          'show': {'id': i + 101, 'name': shows[i]},
        },
    ],
  );
  ApiClient.useClientForTesting(MockClient((request) async {
    if (request.method == 'DELETE') return http.Response('{}', 200);
    if (request.method != 'PUT') throw StateError('Unexpected fixture request');
    const shows = surface == 'shows';
    final ids = (jsonDecode(request.body)[shows ? 'shows' : 'movies'] as List)
        .map((entry) => entry['id'])
        .toList();
    final Iterable<Map> originals = shows
        ? auth.dbUser.favoriteShows!.cast<Map>()
        : auth.dbUser.favoriteMovies!.map((e) => e.toJson());
    return http.Response(
        jsonEncode([
          for (var i = 0; i < ids.length; i++)
            {
              ...originals.firstWhere((entry) => entry['id'] == ids[i]),
              'rank': i + 1
            }
        ]),
        200);
  }));
  runApp(fixtureApp(auth, const _FavouritePreview(shows: surface == 'shows'),
      dark: dark, textScale: scale));
}

class _FavouritePreview extends StatefulWidget {
  const _FavouritePreview({required this.shows});
  final bool shows;
  @override
  State<_FavouritePreview> createState() => _FavouritePreviewState();
}

class _FavouritePreviewState extends State<_FavouritePreview> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showFavouriteRankingSheet(context, shows: widget.shows);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Local favourites fixture')),
        body: Center(
            child: TextButton(
          onPressed: () =>
              showFavouriteRankingSheet(context, shows: widget.shows),
          child: const Text('Edit favourites'),
        )),
      );
}
