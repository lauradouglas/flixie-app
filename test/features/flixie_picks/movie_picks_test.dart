import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/flixie_picks/data/flixie_picks_catalog.dart';
import 'package:flixie_app/features/flixie_picks/models/flixie_pick.dart';
import 'package:flixie_app/features/flixie_picks/presentation/pages/flixie_pick_page.dart';
import 'package:flixie_app/features/flixie_picks/presentation/widgets/flixie_pick_card.dart';
import 'package:flixie_app/features/flixie_picks/presentation/widgets/title_picks_section.dart';
import 'package:flixie_app/features/flixie_picks/presentation/widgets/pick_reader_poll.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/data/regional_title_info_service.dart';
import 'package:flixie_app/features/movies/presentation/pages/movie_detail_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/show_detail_screen.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/models/watch_provider.dart';
import '../../movie_detail_loading_test.dart' as fixture;

const _slug = 'what-to-watch-after-interstellar';
const _title = 'Which bit of Interstellar stayed with you?';
const _cast = 'avengers-doomsday-cast-non-superhero-movies';
const _order = 'what-to-watch-before-avengers-doomsday';
const _poll = {
  'question': 'Which scene stayed with you?',
  'options': [
    {'filmId': 'aftersun', 'label': 'Video messages'},
    {'filmId': 'arrival', 'label': 'The bookshelf'}
  ]
};
Map<String, dynamic> _post(
        {String slug = _slug, String title = _title, Object? poll}) =>
    {
      'title': title,
      'slug': slug,
      'byline': 'Flixie',
      'readMinutes': 4,
      'spoilerFree': false,
      'intro': ['Choose a moment.'],
      'deck': 'A film for each moment.',
      'closingTitle': 'What will you watch next?',
      'coverFilmIds': ['aftersun', 'arrival', 'moon', 'contact'],
      if (poll != null) 'poll': poll,
      'films': [
        for (final (id, mediaId, name, cue) in [
          ('aftersun', 965150, 'Aftersun', 'For the video messages'),
          ('arrival', 329865, 'Arrival', 'For the way time bends'),
          ('moon', 17431, 'Moon', 'For the isolation'),
          ('contact', 686, 'Contact', 'For the mystery'),
        ])
          {
            'id': id,
            'mediaId': mediaId,
            'title': name,
            'cue': cue,
            'source': '',
            'paragraphs': ['Why $name fits.']
          }
      ]
    };
http.Response _json(Object data, [int status = 200]) =>
    http.Response(jsonEncode(data), status,
        headers: {'content-type': 'application/json; charset=utf-8'});
Map<String, dynamic> _link(int id, Map<String, dynamic> post) => {
      'movieIds': [id, 329865],
      'post': post
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() {
    ApiClient.useClientForTesting(null);
    ApiClient.setToken(null);
  });

  test('movies share one anonymous index until expiry or a withdrawn article',
      () async {
    var now = DateTime.utc(2026);
    final catalog = FlixiePicksCatalog(now: () => now);
    final requests = <http.Request>[];
    ApiClient.setToken('never-send');
    ApiClient.useClientForTesting(MockClient((request) async {
      requests.add(request);
      if (request.url.path == '/picks/$_slug' || requests.length > 3) {
        return _json({}, 404);
      }
      return _json({
        'items': [_link(157336, _post())]
      });
    }));
    final matches = await Future.wait([
      catalog.forMovie(157336),
      catalog.forMovie(329865),
      catalog.forMovie(1)
    ]);
    expect(matches.map((list) => list.length), [1, 1, 0]);
    expect(requests.single.url.path, '/picks/links/movies');
    now = now.add(FlixiePicksCatalog.freshness);
    expect((await catalog.forMovie(157336)).single.slug, _slug);
    expect(requests, hasLength(2));
    expect(await catalog.load(slug: _slug), isEmpty);
    expect(await catalog.forMovie(157336), isEmpty);
    expect(requests, hasLength(4));
    expect(
        requests.every((request) => request.headers['Authorization'] == null),
        isTrue);
  });

  test('show links are anonymous, isolated from films and ranked per title',
      () async {
    final catalog = FlixiePicksCatalog();
    final requests = <http.Request>[];
    ApiClient.setToken('never-send');
    final shows = [
      for (final (slug, subject, date) in [
        ('guide-to-another-show', 42, '2026-01-01'),
        ('old-loki-guide', 84958, '2026-01-02'),
        ('new-loki-guide', 84958, '2026-01-03'),
        ('new-roundup', null, '2026-01-04'),
      ])
        {
          'showIds': [84958, 84958, 42],
          'post': {
            ..._post(slug: slug),
            'subjectShowId': subject,
            'publishedAt': date
          },
        }
    ];
    ApiClient.useClientForTesting(MockClient((request) async {
      requests.add(request);
      if (request.url.path == '/picks/links/movies') {
        return _json({
          'items': [_link(84958, _post())]
        });
      }
      if (requests.length > 2) return _json({}, 404);
      return _json({'items': shows});
    }));
    final matches = await Future.wait([
      catalog.forShow(84958),
      catalog.forShow(42),
      catalog.forShow(100),
      catalog.forMovie(84958)
    ]);
    expect(matches[0].map((post) => post.slug), [
      'new-loki-guide',
      'old-loki-guide',
      'new-roundup',
      'guide-to-another-show'
    ]);
    expect(matches[1].first.slug, 'guide-to-another-show');
    expect(matches[2], isEmpty);
    expect(matches[3].single.slug, _slug);
    catalog.invalidateShowLinks();
    expect(await catalog.forShow(84958), isEmpty);
    expect((await catalog.forMovie(84958)).single.slug, _slug);
    expect(requests.map((request) => request.url.path),
        ['/picks/links/shows', '/picks/links/movies', '/picks/links/shows']);
    expect(requests.every((r) => r.headers['Authorization'] == null), isTrue);
  });

  for (final size in [const Size(390, 844), const Size(1194, 834)]) {
    testWidgets('Loki opens its native Pick under viewing options at $size',
        (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      final requests = <String>[];
      final guide = _post(slug: 'loki-guide', title: 'After Loki');
      final roundup = _post(slug: _order, title: 'Before Avengers: Doomsday');
      (roundup['films'] as List).add({
        'id': 'loki',
        'mediaKind': 'show',
        'mediaId': 84958,
        'title': 'Loki',
        'cue': 'Watch the timelines',
        'source': '',
        'paragraphs': ['Follow the timelines.'],
      });
      var withdrawn = false;
      ApiClient.useClientForTesting(MockClient((request) async {
        final path = request.url.path;
        if (path.startsWith('/picks/')) requests.add(path);
        if (path == '/picks/links/shows') {
          return _json({
            'items': [
              {
                'showIds': [84958],
                'post': roundup
              },
              if (!withdrawn)
                {
                  'showIds': [84958],
                  'post': {...guide, 'subjectShowId': 84958}
                },
            ]
          });
        }
        if (path == '/picks/loki-guide') return _json(guide);
        if (path == '/picks/$_order') return _json(roundup);
        if (path == '/shows/id/84958') {
          return _json({
            'id': 84958,
            'name': 'Loki',
            'overview': 'A trickster in time.',
            'seasons': []
          });
        }
        if (path.endsWith('/credits')) return _json({'cast': [], 'crew': []});
        if (path.contains('rating')) return http.Response('null', 200);
        if (path.contains('friend')) return _json({});
        return _json([]);
      }));
      final auth = fixture.GuestAuth();
      addTearDown(auth.dispose);
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (_, __) => const ShowDetailScreen(showId: '84958')),
        GoRoute(
            path: '/picks/:slug',
            builder: (_, state) =>
                FlixiePickPage(slug: state.pathParameters['slug']!)),
      ]);
      addTearDown(router.dispose);
      await t.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            Provider<RegionalTitleInfoService>(
                create: (_) => fixture.FixtureRegionalInfo()),
            Provider<FlixiePicksCatalog>(create: (_) => FlixiePicksCatalog()),
          ],
          child: MaterialApp.router(
              theme: AppTheme.darkTheme, routerConfig: router)));
      await t.pumpAndSettle();
      final card = find.byKey(const ValueKey('show-pick-loki-guide'));
      if (card.evaluate().isEmpty) {
        await t.ensureVisible(find.text('Where to watch'));
        await t.pumpAndSettle();
      }
      expect(card, findsOneWidget);
      expect(t.getTopLeft(card).dy,
          greaterThan(t.getBottomLeft(find.text('Where to watch')).dy));
      expect(find.descendant(of: card, matching: find.byType(FlixiePickPoster)),
          findsNWidgets(4));
      final secondary = find.text('Before Avengers: Doomsday');
      for (final target in [card, secondary]) {
        await t.ensureVisible(target);
        await t.pumpAndSettle();
        await t.tap(target);
        await t.pumpAndSettle();
        expect(find.byType(FlixiePickPage), findsOneWidget);
        await t.pageBack();
        await t.pumpAndSettle();
      }
      expect(requests,
          ['/picks/links/shows', '/picks/loki-guide', '/picks/$_order']);
      withdrawn = true;
      await t
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      await t.pumpAndSettle();
      expect(card, findsNothing);
      expect(find.byKey(const ValueKey('show-pick-$_order')), findsOneWidget);
      expect(requests.last, '/picks/links/shows');
      expect(t.takeException(), isNull);
    });
  }

  for (final size in [const Size(390, 844), const Size(1194, 834)]) {
    testWidgets(
        'movie opens its native recommendation below viewing options at $size',
        (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      final requests = <String>[];
      ApiClient.useClientForTesting(MockClient((request) async {
        requests.add(request.url.path);
        return _json(request.url.path == '/picks/links/movies'
            ? {
                'items': [_link(157336, _post())]
              }
            : _post(poll: _poll));
      }));
      final auth = fixture.GuestAuth(), movies = fixture.DelayedMovies();
      addTearDown(auth.dispose);
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (_, __) => const MovieDetailScreen(movieId: '157336')),
        GoRoute(
            path: '/picks/:slug',
            builder: (_, state) =>
                FlixiePickPage(slug: state.pathParameters['slug']!)),
      ]);
      addTearDown(router.dispose);
      await t.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            Provider<MovieService>.value(value: movies),
            Provider<RegionalTitleInfoService>(
                create: (_) => fixture.FixtureRegionalInfo()),
            Provider<FlixiePicksCatalog>(create: (_) => FlixiePicksCatalog()),
          ],
          child: MaterialApp.router(
              theme: AppTheme.darkTheme, routerConfig: router)));
      movies.core[157336]!.complete(const Movie(
          id: 157336,
          title: 'Interstellar',
          runtime: 169,
          overview: 'A journey through space.'));
      movies.providers.complete([
        const WatchProvider(
            id: 1,
            providerName: 'Fixture Cinema',
            displayPriority: 1,
            logoPath: '',
            tvShows: true,
            movies: true,
            isVisible: true,
            supportsGb: true,
            supportsUs: true,
            availabilityTypes: {'flatrate'})
      ]);
      movies.reviews.complete([]);
      await t.pumpAndSettle();
      final card = find.byKey(const ValueKey('movie-pick-$_slug'));
      if (card.evaluate().isEmpty) {
        await t.ensureVisible(find.text('Where to watch'));
        await t.pumpAndSettle();
      }
      expect(card, findsOneWidget);
      expect(t.getTopLeft(card).dy,
          greaterThan(t.getBottomLeft(find.text('Where to watch')).dy));
      expect(find.descendant(of: card, matching: find.byType(FlixiePickPoster)),
          findsNWidgets(4));
      await t.ensureVisible(card);
      await t.pumpAndSettle();
      await t.tap(card);
      await t.pumpAndSettle();
      expect(find.byType(FlixiePickPage), findsOneWidget);
      expect(find.text('Your next recommended watch'), findsOneWidget);
      expect(find.text('For the video messages'), findsOneWidget);
      await t.ensureVisible(find.text('Jump to reader poll'));
      await t.tap(find.text('Jump to reader poll'));
      await t.pumpAndSettle();
      await t.tap(find.text('Video messages'));
      await t.pumpAndSettle();
      final match = find.text('Your next recommended watch · Aftersun');
      await t.ensureVisible(match);
      await t.tap(match);
      await t.pumpAndSettle();
      expect(find.text('Why Aftersun fits.').hitTestable(), findsOneWidget);
      expect(requests.where((path) => path.contains('/picks/')),
          ['/picks/links/movies', '/picks/$_slug']);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(card, findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets(
      'large text reflows two Doomsday links and the cast article has no poll',
      (t) async {
    t.view.physicalSize = const Size(320, 760);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    const title = 'You’ve seen them save the world';
    final cast = _post(slug: _cast, title: title);
    ApiClient.useClientForTesting(MockClient(
        (request) async => _json(request.url.path == '/picks/links/movies'
            ? {
                'items': [
                  _link(1003596,
                      _post(slug: _order, title: 'Before Avengers: Doomsday')),
                  _link(1003596, cast)
                ]
              }
            : cast)));
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(
              body: SingleChildScrollView(
                  child: TitlePicksSection.movie(id: 1003596)))),
      GoRoute(
          path: '/picks/$_cast',
          builder: (_, __) => const FlixiePickPage(slug: _cast)),
    ]);
    addTearDown(router.dispose);
    await t.pumpWidget(Provider<FlixiePicksCatalog>(
        create: (_) => FlixiePicksCatalog(),
        child: MaterialApp.router(
            routerConfig: router,
            theme: AppTheme.darkTheme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.6)),
                child: child!))));
    await t.pumpAndSettle();
    expect(find.text('Before Avengers: Doomsday'), findsOneWidget);
    await t.ensureVisible(find.text(title));
    await t.tap(find.text(title));
    await t.pumpAndSettle();
    expect(find.text('Pick an actor'), findsOneWidget);
    expect(find.byType(PickReaderPoll), findsNothing);
    expect(t.takeException(), isNull);
  });

  test(
      'invalid poll options never take an article down or expose partial results',
      () {
    final invalid = {
      ..._poll,
      'options': [
        {'filmId': 'arrival', 'label': 'One'},
        {'filmId': 'arrival', 'label': 'Two'},
      ]
    };
    expect(FlixiePick.fromJson(_post(poll: invalid)).poll, isNull);
    final poll = FlixiePick.fromJson(_post(poll: _poll)).poll!;
    expect(
        () =>
            poll.receipt({'filmId': 'arrival', 'totalVotes': 1, 'results': []}),
        throwsFormatException);
  });

  testWidgets(
      'only a confirmed vote reveals percentages, edits are explicit and account-scoped',
      (t) async {
    final pick = FlixiePick.fromJson(_post(poll: {..._poll, 'mode': 'titles'}));
    final writes = <http.Request>[];
    var reads = 0;
    String? choice;
    ApiClient.setToken('fixture');
    ApiClient.useClientForTesting(MockClient((request) async {
      if (request.method == 'PUT') {
        writes.add(request);
        if (writes.length == 1) return _json({}, 400);
        choice = jsonDecode(request.body)['filmId'];
      } else {
        reads++;
      }
      return _json(choice == null
          ? {'filmId': null}
          : {
              'filmId': choice,
              'totalVotes': 4,
              'results': [
                {
                  'filmId': 'aftersun',
                  'percentage': choice == 'aftersun' ? 75 : 50
                },
                {
                  'filmId': 'arrival',
                  'percentage': choice == 'aftersun' ? 25 : 50
                },
              ]
            });
    }));
    Future<void> open(String? id) async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: PickReaderPoll(
                      pick: pick,
                      ownerId: id,
                      onMatch: (_) =>
                          fail('Title votes do not suggest another film.'))))));
      await t.pumpAndSettle();
    }

    Future<void> tap(String text) async {
      await t.tap(find.text(text));
      await t.pumpAndSettle();
    }

    await open('reader-a');
    expect(reads, 1);
    await tap('Video messages');
    expect(writes, isEmpty);
    expect(find.textContaining('%'), findsNothing);
    expect(find.textContaining('Your next recommended watch'), findsNothing);
    await tap('Vote');
    expect(find.textContaining('Couldn’t confirm'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
    await tap('Vote');
    expect(writes.last.url.path, '/users/me/picks/$_slug/poll');
    expect(jsonDecode(writes.last.body), {'filmId': 'aftersun'});
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(find.text('4 votes'), findsOneWidget);
    await tap('Change vote');
    await tap('The bookshelf');
    await tap('Cancel');
    expect(writes, hasLength(2));
    expect(find.text('75%'), findsOneWidget);
    await tap('Change vote');
    await tap('The bookshelf');
    await tap('Update vote');
    expect(jsonDecode(writes.last.body), {'filmId': 'arrival'});
    expect(find.text('50%'), findsNWidgets(2));
    await open(null);
    expect(reads, 1);
    expect(find.textContaining('%'), findsNothing);
    await open('reader-a');
    expect(find.text('50%'), findsNWidgets(2));
    choice = null;
    await open('reader-b');
    expect(reads, 3);
    expect(find.textContaining('%'), findsNothing);
    expect(writes, hasLength(3));
  });
}
