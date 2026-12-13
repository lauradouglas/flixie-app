// Isolated marketing captures of native widgets, with fictional accounts.
// The HTTP client is fully mocked; images are read from the local cache only.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file/local.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/movies/presentation/pages/movie_detail_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/show_detail_screen.dart';
import 'package:flixie_app/features/profile/presentation/pages/profile_diary_screen.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/watchlist_screen.dart';
import 'package:flixie_app/features/watch_plans/presentation/pages/unified_watch_plans_page.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

import '../patrol_test/support/store_screenshot_fixture.dart';
import 'capture_play_store_20261205.dart' show promoApp;

const campaign = 'design/marketing/feature-films-2026-12-08';
const planOnly = bool.fromEnvironment('PROMO_PLAN_ONLY');
const diaryOnly = bool.fromEnvironment('PROMO_DIARY_ONLY');
const output =
    '$campaign/captures-${diaryOnly ? "v6" : planOnly ? "v5" : "v4"}';
const physicalHeight = diaryOnly ? 3150.0 : 2520.0;
const logicalSize = Size(1080 / 2.625, physicalHeight / 2.625);
const promoMovies = <Map<String, dynamic>>[
  {
    'id': 1368337,
    'title': 'The Odyssey',
    'posterPath': '/5rhTDKUhPYvpdQIijFIs5VoWsON.jpg',
    'backdropUrl': '/sSIzzVhhLfgLKVBcAUv0X6cLYz9.jpg',
    'releaseDate': '2026-07-17',
    'runtime': 173,
    'overview': 'Odysseus faces a perilous journey home after the Trojan War.',
    'genres': [
      {'id': 12, 'name': 'Adventure'},
    ],
  },
  {
    'id': 299534,
    'title': 'Avengers: Endgame',
    'posterPath': '/or06FN3Dka5tukK1e9sl16pB3iy.jpg',
    'backdropPath': '/7RyHsO4yDXtBv1zUU3mTpHeQ0d5.jpg',
    'releaseDate': '2019-04-25',
    'runtime': 181,
    'overview': 'The Avengers reunite for one final mission.',
    'genres': [
      {'id': 28, 'name': 'Action'},
      {'id': 12, 'name': 'Adventure'},
    ],
  },
  {
    'id': 348,
    'title': 'Alien',
    'posterPath': '/vfrQk5IPloGg1v9Rzbh2Eg3VGyM.jpg',
    'backdropPath': '/hdHIjZxq3SWFqpAz4NFhdbud0iz.jpg',
    'releaseDate': '1979-09-06',
    'runtime': 117,
    'genres': [
      {'id': 878, 'name': 'Science Fiction'},
      {'id': 27, 'name': 'Horror'},
    ],
  },
  {
    'id': 157336,
    'title': 'Interstellar',
    'posterPath': '/gEU2QniE6E77NI6lCU6MxlNBvIx.jpg',
    'backdropPath': '/pbrkL804c8yAv3zBZR4QPEafpAR.jpg',
    'releaseDate': '2014-11-07',
    'runtime': 169,
    'genres': [
      {'id': 878, 'name': 'Science Fiction'},
      {'id': 18, 'name': 'Drama'},
    ],
  },
];

Map<String, dynamic> offer(
        int id, int providerId, String name, String logo, List<String> types) =>
    {
      'id': providerId,
      'providerName': name,
      'logoPath': '/$logo',
      'displayPriority': providerId == 337 ? 0 : providerId,
      'availabilityTypes': types,
      'movies': true,
      'tvShows': false,
      'supportsGb': true,
      'watchUrl': 'https://www.themoviedb.org/movie/$id/watch?locale=GB',
    };

// UK offer types checked 8 December 2026. No prices are invented or collected.
// Nolan's Odyssey is purchase-only in the current verified listing.
List<Map<String, dynamic>> promoOffers(int id) => [
      if (id == 299534 || id == 348)
        offer(id, 337, 'Disney Plus', '5eZ872CghnHFLB1j8grszbrx0dx.png',
            ['flatrate']),
      offer(id, 2, 'Apple TV Store', 'qdEGArH3lKfFnAtYXMkSYk5wxuG.png',
          [if (id != 1368337) 'rent', 'buy']),
      offer(id, 10, 'Amazon Video', 'jn6TLbtaTZntTRX9UYucHJvpQx1.png',
          [if (id != 1368337) 'rent', 'buy']),
    ];

class PromoAuth extends StoreScreenshotAuth {
  @override
  User get dbUser => super.dbUser.copyWith(
        movieWatchlist: [
          for (final movie in promoMovies)
            WatchlistMovie.fromJson({
              'id': 'promo-${movie['id']}',
              'userId': 'store-viewer',
              'movieId': movie['id'],
              'createdAt':
                  '2026-12-0${7 - promoMovies.indexOf(movie)}T12:00:00Z',
              'movie': movie,
            }),
        ],
        showWatchlist: [],
      );

  @override
  Set<int> get cachedUserWatchProviderIds => {337};

  @override
  Map<int, List<WatchProvider>> get cachedWatchProvidersByMovieId => {
        for (final movie in promoMovies)
          movie['id'] as int: promoOffers(movie['id'] as int)
              .map(WatchProvider.fromJson)
              .toList(),
      };
}

class PromoImages implements BaseCacheManager {
  final files = const LocalFileSystem();
  final loaded = <String>{};

  @override
  Stream<FileResponse> getFileStream(String url,
      {String? key,
      Map<String, String>? headers,
      bool withProgress = false}) async* {
    final name = Uri.parse(url).pathSegments.last;
    final aliases = {
      '5rhTDKUhPYvpdQIijFIs5VoWsON.jpg':
          'design/marketing/watchlist-reel-2026-11-07/inputs/odyssey.jpg',
      '2s6IPLtfw0GiMxlJznb1TkA6KXk.jpg':
          'output/corporate-tablet-2026-10-28/newsroom-poster.jpg',
    };
    final own = File('$output/artwork/$name');
    final old = File(
        'design/marketing/flixie-promo-refresh-2026-11-29/captures/artwork/$name');
    final source = own.existsSync()
        ? own
        : old.existsSync()
            ? old
            : File(aliases[name] ??
                'output/corporate-tablet-2026-10-28/fixtures/$name');
    if (!source.existsSync()) throw StateError('Missing local image $url');
    if (source.path != own.path) source.copySync(own.path);
    loaded.add(url);
    yield FileInfo(files.file(own.path), FileSource.Cache, DateTime(2030), url);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class PromoBinding extends WidgetsFlutterBinding {
  @override
  ViewConfiguration createViewConfigurationFor(RenderView view) =>
      const ViewConfiguration(
          logicalConstraints: BoxConstraints.tightFor(
              width: 1080 / 2.625, height: physicalHeight / 2.625),
          physicalConstraints:
              BoxConstraints.tightFor(width: 1080, height: physicalHeight),
          devicePixelRatio: 2.625);
}

Iterable<Element> elements(Element root) sync* {
  yield root;
  final children = <Element>[];
  root.visitChildren(children.add);
  for (final child in children) {
    yield* elements(child);
  }
}

void require(bool condition, String message) {
  if (!condition) throw StateError(message);
}

Future<void> main() async {
  final binding = PromoBinding();
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  Directory('$output/artwork').createSync(recursive: true);
  final errors = <String>[];
  FlutterError.onError = (details) {
    errors.add(details.exceptionAsString());
    stderr.writeln(details);
  };
  SharedPreferences.setMockInitialValues({'hide_episode_spoilers': false});
  final images = PromoImages();
  CachedNetworkImageProvider.defaultCacheManager = images;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 512 * 1024 * 1024;
  for (final family in [
    'Manrope',
    'Roboto',
    '.SF Pro Display',
    '.SF Pro Text',
    'Ahem'
  ]) {
    await (FontLoader(family)
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
  }
  await (FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
      .load();
  final fixture = StoreScreenshotFixture();
  final diaryMovies =
      (jsonDecode(File('$campaign/poster-swap-source.json').readAsStringSync())[
              'movies'] as List)
          .take(4)
          .map((m) => Map<String, dynamic>.from(m as Map))
          .toList();
  const diaryNotes = [
    'Still feels like movie magic.',
    'One to talk about afterwards.',
    'That final act. Incredible.',
    'WHATS IN THE BOX',
  ];
  final dune = Map<String, dynamic>.from(
      (jsonDecode(File('$campaign/poster-swap-source.json').readAsStringSync())[
              'movies'] as List)
          .singleWhere((movie) => movie['id'] == 1170608) as Map);
  final dunePlan = {
    ...screenshotUnifiedPlan,
    'movies': [1170608],
    'selectedMovieId': 1170608,
    'votes': {
      'store-viewer': [1170608]
    },
    'films': [dune],
    'schedule': {'at': '2026-12-18T19:30:00Z', 'dateOnly': false},
  };
  final ratings =
      (jsonDecode(File('$campaign/ratings-source.json').readAsStringSync())
          as Map<String, dynamic>)['movies'] as List;
  final show = Map<String, dynamic>.from(
      (jsonDecode(File('$campaign/body-promo-metadata.json').readAsStringSync())
          as Map<String, dynamic>)['show'] as Map)
    ..addAll({'voteCount': 0, 'flixieRatingCount': 0, 'flixieScore': null});
  for (final season in show['seasons'] as List) {
    for (final episode in season['episodes'] as List) {
      episode['watched'] = (episode['episodeNumber'] as int) <= 4;
      if (episode['watched'] == true) {
        episode['watchedAt'] = '2026-12-06T19:30:00Z';
      }
    }
  }
  final showProviders = [
    for (final provider in (jsonDecode(
            File('$campaign/body-providers-source.json').readAsStringSync())
        as Map<String, dynamic>)['providers']['stream'] as List)
      {
        ...provider as Map,
        'id': provider['providerId'],
        'availabilityTypes': ['flatrate'],
        'movies': false,
        'tvShows': true,
        'supportsGb': true,
      }
  ];
  final requests = <String>[];
  ApiClient.useClientForTesting(MockClient((request) async {
    final path = request.url.path;
    requests.add('${request.method} $path');
    Object? data;
    final movie = RegExp(r'^/movies/id/(\d+)$').firstMatch(path);
    final providers =
        RegExp(r'^/movies/(\d+)/GB/watch/providers$').firstMatch(path);
    if (path == '/watch-plans/store-movie-night') {
      data = dunePlan;
    } else if (path == '/movies/id/1170608') {
      data = dune;
    } else if (movie != null) {
      final rating = ratings.firstWhere((m) => m['id'] == int.parse(movie[1]!));
      data = {
        ...promoMovies.firstWhere((m) => m['id'] == int.parse(movie[1]!)),
        'voteCount': 0,
        'tmdbVoteAverage': rating['tmdbVoteAverage'],
        'tmdbVoteCount': rating['tmdbVoteCount'],
      };
    } else if (providers != null) {
      data = promoOffers(int.parse(providers[1]!));
    } else if (path == '/shows/id/291507') {
      data = show;
    } else if (path == '/shows/291507/GB/watch/providers') {
      data = showProviders;
    } else if (path == '/shows/by-ids') {
      data = [show];
    } else if (path == '/users/store-viewer/watch-providers') {
      data = {
        'watchProviders': [promoOffers(348).first]
      };
    } else if (path == '/users/store-viewer/movie/watches') {
      data = [
        for (final (index, film) in (diaryOnly
                ? diaryMovies
                : [
                    promoMovies[1],
                    promoMovies[2],
                    promoMovies[3],
                    promoMovies[0]
                  ])
            .indexed)
          {
            'id': 'promo-diary-$index',
            'userId': 'store-viewer',
            'movieId': film['id'],
            'watchedAt': '2026-12-0${3 + index}T19:30:00Z',
            'rating': (diaryOnly ? [9, 10, 9, 9] : [9, 9, 10, 8])[index],
            'recommended': true,
            'notes': (diaryOnly
                ? diaryNotes
                : [
                    'A proper big-screen rewatch.',
                    'Lights off. Volume up.',
                    'Still thinking about that ending.',
                    'One for the biggest screen.'
                  ])[index],
            'watchedAtCinema': !diaryOnly && index == 3,
            if (index == 0) 'companions': [screenshotFriend],
            'removed': false,
            'movie': film
          }
      ];
    } else if (path == '/safety/blocks') {
      data = [];
    } else if (path.endsWith('/regional-info')) {
      data = {'region': 'GB', 'certifications': [], 'releases': []};
    } else {
      final alias = path
          .replaceAll('/299534', '/157336')
          .replaceAll('/348', '/157336')
          .replaceAll('/291507', '/15621');
      final copy =
          http.Request(request.method, request.url.replace(path: alias))
            ..headers.addAll(request.headers)
            ..bodyBytes = request.bodyBytes;
      data = jsonDecode(
          (await http.Response.fromStream(await fixture.client.send(copy)))
              .body);
    }
    dynamic normalise(dynamic value) {
      if (value is List) return value.map(normalise).toList();
      if (value is Map) {
        final result = value.map((key, item) => MapEntry(key, normalise(item)));
        if (result['username'] is String) {
          final name = result['username'] == 'jamie' ? 'astronaut' : 'cat';
          result['avatar'] = {
            'id': name == 'astronaut' ? 1 : 2,
            'key': name,
            'displayName': name,
            'storagePath': 'offline/$name',
            'imageUrl': 'https://fixtures.flixie.invalid/$name.png'
          };
        }
        return result;
      }
      return value;
    }

    return http.Response(jsonEncode(normalise(data)), 200,
        headers: {'content-type': 'application/json; charset=utf-8'});
  }));
  final router = GoRouter(initialLocation: '/blank', routes: [
    GoRoute(path: '/blank', builder: (_, __) => const SizedBox.shrink()),
    GoRoute(path: '/watchlist', builder: (_, __) => const WatchlistScreen()),
    GoRoute(
        path: '/plan',
        builder: (_, __) =>
            const UnifiedWatchPlansPage(id: 'store-movie-night')),
    GoRoute(
        path: '/show',
        builder: (_, __) => const ShowDetailScreen(showId: '291507')),
    GoRoute(
        path: '/diary',
        builder: (_, __) => ProfileDiaryScreen(today: DateTime(2026, 12, 6))),
    GoRoute(
        path: '/odyssey',
        builder: (_, __) => const MovieDetailScreen(movieId: '1368337')),
    GoRoute(
        path: '/endgame',
        builder: (_, __) => const MovieDetailScreen(movieId: '299534')),
    GoRoute(
        path: '/alien',
        builder: (_, __) => const MovieDetailScreen(movieId: '348')),
    GoRoute(
        path: '/interstellar',
        builder: (_, __) => const MovieDetailScreen(movieId: '157336')),
  ]);
  final boundary = GlobalKey();
  runApp(MediaQuery(
      data: const MediaQueryData(size: logicalSize, devicePixelRatio: 2.625),
      child: RepaintBoundary(
          key: boundary, child: promoApp(PromoAuth(), router))));
  Future<void> settle() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    binding.ensureVisualUpdate();
    await binding.endOfFrame;
  }

  Future<void> open(String route) async {
    router.go('/blank');
    await settle();
    router.push<void>(route);
    await settle();
  }

  Future<void> press(String label) async {
    final found = elements(binding.rootElement!)
        .where((e) => e.widget is Text && (e.widget as Text).data == label)
        .firstOrNull;
    require(found != null, 'Missing native action $label');
    VoidCallback? action;
    found!.visitAncestorElements((e) {
      final w = e.widget;
      if (w is ButtonStyleButton) action = w.onPressed;
      if (w is InkResponse) action = w.onTap;
      if (w is GestureDetector) action = w.onTap;
      return action == null;
    });
    require(action != null, 'Disabled native action $label');
    action!();
    await settle();
  }

  Future<void> capture(String name) async {
    for (var retry = 0; retry < 30; retry++) {
      final pending = elements(binding.rootElement!)
          .where((e) =>
              e.widget is CachedNetworkImage &&
              !elements(e).any((child) =>
                  child.widget is RawImage &&
                  (child.widget as RawImage).image != null))
          .toList();
      if (pending.isEmpty) break;
      await settle();
      require(retry < 29,
          'Artwork still loading: ${pending.map((e) => (e.widget as CachedNetworkImage).imageUrl).toList()}');
    }
    await settle();
    require(errors.isEmpty, 'Flutter errors: $errors');
    require(fixture.unexpectedRequests.isEmpty,
        'Unexpected mocked requests: ${fixture.unexpectedRequests}');
    final image = await (boundary.currentContext!.findRenderObject()!
            as RenderRepaintBoundary)
        .toImage(pixelRatio: 2.625);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$output/$name.png').writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
    final layout = <Map<String, Object?>>[];
    for (final e in elements(binding.rootElement!)) {
      final widget = e.widget;
      if (widget is! Text) continue;
      final box = e.findRenderObject();
      if (box is! RenderBox || !box.hasSize) continue;
      final pos = box.localToGlobal(Offset.zero);
      layout.add({
        'text': widget.data,
        'rect': [
          pos.dx * 2.625,
          pos.dy * 2.625,
          box.size.width * 2.625,
          box.size.height * 2.625
        ]
      });
    }
    await File('$output/$name.layout.json').writeAsString(jsonEncode(layout));
    stdout.writeln('Captured $name');
  }

  await settle();
  if (diaryOnly) {
    await open('/diary');
    await capture('diary');
    final texts = elements(binding.rootElement!)
        .where((e) => e.widget is Text)
        .map((e) => (e.widget as Text).data)
        .toSet();
    for (final film in diaryMovies) {
      require(
          texts.contains(film['title']), 'Missing diary film ${film['title']}');
    }
    require(texts.contains('WHATS IN THE BOX'), 'Missing requested Se7en note');
    require(texts.contains('Watched with') && texts.contains('jamie'),
        'Missing shared diary watch');
    await File('$output/diary-capture-receipt.json').writeAsString(jsonEncode({
      'date': '2026-12-08',
      'source':
          'Current native diary widgets in a taller capture viewport; fictional offline account; mocked API and local artwork only',
      'physicalSize': [1080, physicalHeight],
      'films': diaryMovies.map((m) => m['title']).toList(),
      'personalRatings': [9, 10, 9, 9],
      'fictionalNotes': diaryNotes,
      'companion':
          'Jamie on Jurassic Park, preserving EARLY_ADOPTER avatar border',
      'metadataSource': 'poster-swap-source.json',
      'requests': requests,
      'artwork': images.loaded.toList(),
      'errors': errors,
    }));
    stdout.writeln(
        'Matching diary entries and exact Se7en note captured with mocked API only.');
    exit(0);
  }
  if (planOnly) {
    await open('/plan');
    await capture('dune-watch-plan');
    await File('$output/plan-capture-receipt.json').writeAsString(jsonEncode({
      'date': '2026-12-08',
      'source':
          'Current native Watch Plan widgets; fictional offline account; mocked API and local images only',
      'film': dune,
      'plan': dunePlan,
      'schedule': 'Fictional cinema plan, 18 December 2026, 7:30pm UK',
      'metadataSource': 'poster-swap-source.json',
      'officialFilmSource': 'https://www.dunemovie.com/',
      'requests': requests,
      'artwork': images.loaded.toList(),
      'errors': errors,
    }));
    stdout.writeln('Dune Watch Plan captured with mocked API only.');
    exit(0);
  }
  await open('/watchlist');
  await capture('watchlist');
  await open('/diary');
  await capture('diary');
  await open('/odyssey');
  await press('Buy');
  await capture('odyssey-buy');
  await open('/endgame');
  await press('Rent');
  await capture('endgame-rent');
  await open('/alien');
  await capture('alien-detail');
  await open('/interstellar');
  await capture('interstellar-detail');
  await open('/show');
  await capture('the-body');
  await File('$output/capture-receipt.json').writeAsString(jsonEncode({
    'date': '2026-12-08',
    'region': 'GB',
    'source':
        'Current native Flutter widgets; fictional offline account; no live API access',
    'films': promoMovies.map((m) => m['title']).toList(),
    'ratings':
        'Verified TMDB fallback scores from ratings-source.json; no invented Flixie community ratings',
    'diaryCompanion':
        'Fictional Jamie on the Endgame entry, preserving EARLY_ADOPTER avatar border',
    'show':
        'The Body (2026), first four episodes watched in the fictional profile; next S1 E5 Faking It, 57 min',
    'episodeMetadataSource': 'https://www.netflix.com/title/81983578',
    'offerSources': [
      'https://www.justwatch.com/uk/movie/the-odyssey-2026',
      'https://www.justwatch.com/uk/movie/avengers-endgame',
      'https://www.justwatch.com/uk/movie/alien',
      'https://www.justwatch.com/uk/movie/interstellar'
    ],
    'odyssey': 'Verified purchase options; no rental invented',
    'backdrops':
        'Matching landscape art for all four film headers; portrait posters retained',
    'requests': requests,
    'artwork': images.loaded.toList(),
    'errors': errors,
  }));
  stdout.writeln(
      'Seven film/provider/TV captures completed with mocked API only.');
  exit(0);
}
