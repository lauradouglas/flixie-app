import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/features/social/data/genre_community_service.dart';
import 'package:flixie_app/features/social/presentation/pages/community_space_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/genre_community_feed_screen.dart';
import 'package:flixie_app/features/social/presentation/widgets/community_follow_button.dart';
import 'package:flixie_app/features/social/presentation/widgets/community_media.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watched_movie.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flixie_app/models/favorite_movie.dart';
import '../../community_space_test.dart' show SpaceFixture, showSpace, tapSpace;
import '../../genre_communities_test.dart' show FakeGenres, genrePost;
import '../../support/api_fixture.dart';
import '../../support/watchlist_auth.dart';

class _Viewer extends TestAuth {
  List<dynamic> shows = [];
  @override
  User get dbUser => super.dbUser.copyWith(showWatchlist: shows);
  @override
  void updateUserList(
      {List<WatchedMovie>? watchedMovies,
      List<dynamic>? watchedShows,
      List<WatchlistMovie>? movieWatchlist,
      List<dynamic>? showWatchlist,
      List<FavoriteMovie>? favoriteMovies,
      List<dynamic>? favoriteShows,
      List<dynamic>? favoritePeople}) {
    if (showWatchlist != null) shows = showWatchlist;
    notifyListeners();
  }
}

class _Spaces extends SpaceFixture {
  @override
  Future<Map<String, dynamic>> get(int id, String path,
      [Map<String, String> query = const {}]) async {
    if (path == '/people') {
      expect(query['reviewPreview'], 'true');
      return {
        'items': [
          {
            ...author,
            'isFollowing': true,
            'recentReview': {
              'reviewId': 'r1',
              'kind': 'show',
              'title': 'Attack on Titan',
              'posterPath': '/a.jpg'
            }
          },
          {
            'id': 'viewer',
            'username': 'Me',
            'profileBadges': <String>[],
            'isFollowing': false
          }
        ]
      };
    }
    if (path == '/discover') {
      calls.add(query.toString());
      final show = query['filter'] == 'show';
      final more = query.containsKey('offset');
      return {
        'items': [
          {
            'kind': show ? 'show' : 'movie',
            'id': more ? 128 : 129,
            'title': show
                ? 'Attack on Titan'
                : more
                    ? 'Princess Mononoke'
                    : 'Spirited Away',
            'year': show
                ? '2013'
                : more
                    ? '1997'
                    : '2001',
            'average': 8.7,
            'count': 12,
            'posterPath': '/a.jpg'
          }
        ],
        if (!more) 'nextOffset': 20
      };
    }
    return super.get(id, path, query);
  }
}

class _Reviews extends FakeGenres {
  final requests = <(String, String, String?)>[];
  @override
  Future<GenreCommunityPage> feed(int id,
      {String sort = 'latest', String? cursor, String filter = 'all'}) async {
    requests.add((filter, sort, cursor));
    return GenreCommunityPage(
        community: GenreCommunity(id: id, name: 'Anime', joined: true),
        items: [
          genrePost('first', spoiler: true),
          genrePost('second', spoiler: true)
        ],
        ratings: {
          348: const GenreMemberRating(7.8, 12)
        });
  }
}

Widget _space(_Spaces data, String section) => Scaffold(
    body: SpaceCollection(
        communityId: -1,
        communityName: 'Anime',
        service: data,
        section: section,
        joined: true));

Future<GoRouter> _show(WidgetTester t, Widget child,
    {_Viewer? viewer, MovieRatingPrivacy? privacy}) async {
  final auth = viewer ?? _Viewer();
  addTearDown(auth.dispose);
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, __) => child),
    for (final path in [
      '/community/profiles/:user',
      '/community/posts/:user/:type/:id',
      '/movies/:id',
      '/shows/:id'
    ])
      GoRoute(
          path: path,
          builder: (_, state) => Scaffold(body: Text(state.uri.path)))
  ]);
  addTearDown(router.dispose);
  await t.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        if (privacy != null)
          ChangeNotifierProvider<MovieRatingPrivacy>.value(value: privacy),
      ],
      child:
          MaterialApp.router(theme: AppTheme.darkTheme, routerConfig: router)));
  await t.pumpAndSettle();
  return router;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
      'Discover explains ranking, opens the right media type and pages below the first result',
      (t) async {
    final data = _Spaces();
    final router = await _show(t, _space(data, 'discover'));
    expect(find.text('2001 · Film'), findsOneWidget);
    expect(find.text('12 Anime members'), findsOneWidget);
    expect(find.text('More from Anime'), findsNothing);
    await tapSpace(t, 'Ranking');
    expect(find.text('How Discover works'), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);
    await tapSpace(t, 'Got it');
    await tapSpace(t, 'Spirited Away');
    expect(find.text('/movies/129'), findsOneWidget);
    router.pop();
    await t.pumpAndSettle();
    await tapSpace(t, 'Load more');
    expect(data.calls.last, contains('offset: 20'));
    expect(find.text('More from Anime'), findsOneWidget);
    expect(find.text('Spirited Away'), findsOneWidget);
    expect(find.text('Princess Mononoke'), findsOneWidget);
    await tapSpace(t, 'Shows');
    expect(data.calls.last, isNot(contains('offset:')));
    expect(find.text('2013 · Show'), findsOneWidget);
    await t.tap(find.byType(CommunityPoster).first);
    await t.pumpAndSettle();
    expect(find.text('/shows/129'), findsOneWidget);
  });

  testWidgets(
      'Discover respects rate-first, saves a show once and follows external library edits',
      (t) async {
    final data = _Spaces();
    final viewer = _Viewer();
    final privacy = MovieRatingPrivacy()
      ..userId = 'viewer'
      ..loaded = true
      ..enabled = true;
    addTearDown(privacy.dispose);
    final writes = <String>[];
    useApiFixture(MockClient((r) async {
      writes.add('${r.method} ${r.url.path}');
      return http.Response('{}', 200);
    }));
    await _show(t, _space(data, 'discover'), viewer: viewer, privacy: privacy);
    expect(find.text('Rate first to reveal community scores'), findsOneWidget);
    expect(find.text('8.7/10'), findsNothing);
    privacy.ratingSaved('viewer', 129, 8);
    await t.pumpAndSettle();
    expect(find.text('8.7/10'), findsOneWidget);
    await tapSpace(t, 'Shows');
    await t.tap(find.text('Watchlist'));
    await t.tap(find.text('Watchlist'));
    await t.pumpAndSettle();
    expect(writes, ['POST /users/viewer/show/watchlist/129']);
    expect(find.text('Saved'), findsOneWidget);
    await tapSpace(t, 'Films');
    expect(find.text('Watchlist'), findsOneWidget);
    await tapSpace(t, 'Shows');
    expect(find.text('Saved'), findsOneWidget);
    viewer.updateUserList(showWatchlist: []);
    await t.pumpAndSettle();
    expect(find.text('Watchlist'), findsOneWidget);
  });

  testWidgets(
      'Reviews reveals only the chosen review and links to the original thread',
      (t) async {
    final data = _Reviews();
    final router = await _show(t,
        GenreCommunityFeedScreen(genreId: -1, service: data, embedded: true));
    expect(find.text('Review contains spoilers'), findsNWidgets(2));
    expect(find.text('A secret ending'), findsNothing);
    expect(find.text('4/10'), findsNWidgets(2));
    expect(find.text('Anime · 7.8/10 · 12 members'), findsNWidgets(2));
    expect(
        find.descendant(
            of: find.byType(GenreReviewCard), matching: find.byType(Divider)),
        findsOneWidget);
    await t.tap(find.text('Reveal review').first);
    await t.pumpAndSettle();
    expect(find.text('A secret ending'), findsOneWidget);
    expect(find.text('A thoughtful take first'), findsOneWidget);
    expect(find.text('A thoughtful take second'), findsNothing);
    await tapSpace(t, 'Read & discuss');
    expect(find.text('/community/posts/member/movie-review/first'),
        findsOneWidget);
    router.pop();
    await t.pumpAndSettle();
    expect(find.text('A secret ending'), findsNothing);
    await tapSpace(t, 'Shows');
    await tapSpace(t, 'Latest');
    await tapSpace(t, 'Popular');
    expect(data.requests.last, ('show', 'popular', null));
    await tapSpace(t, 'Films');
    expect(data.requests.last, ('movie', 'popular', null));
  });

  testWidgets(
      'People has separate review and profile links and no self-follow action',
      (t) async {
    final router = await _show(t, _space(_Spaces(), 'people'));
    expect(find.text('Meet the members'), findsOneWidget);
    expect(find.text('View profile & reviews'), findsOneWidget);
    expect(find.byType(CommunityFollowButton), findsOneWidget);
    expect(find.text('Following'), findsOneWidget);
    expect(find.byType(Divider), findsOneWidget);
    await tapSpace(t, 'Attack on Titan');
    expect(find.text('/community/posts/ellis/show-review/r1'), findsOneWidget);
    router.pop();
    await t.pumpAndSettle();
    await tapSpace(t, 'Ellis');
    expect(find.text('/community/profiles/ellis'), findsOneWidget);
  });

  for (final (size, scale) in [
    (const Size(320, 640), 2.0),
    (const Size(844, 390), 1.3),
    (const Size(820, 1060), 1.0)
  ]) {
    testWidgets('member tabs stay readable at $size and $scale text',
        (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.reset);
      for (final page in [
        _space(_Spaces(), 'discover'),
        GenreCommunityFeedScreen(
            genreId: -1, service: _Reviews(), embedded: true),
        _space(_Spaces(), 'people')
      ]) {
        await showSpace(
            t,
            MediaQuery(
                data: MediaQueryData(
                    size: size, textScaler: TextScaler.linear(scale)),
                child: page));
        await t.drag(find.byType(CustomScrollView), const Offset(0, -350));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }
    });
  }
}
