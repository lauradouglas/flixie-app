import 'dart:convert';

import 'package:flixie_app/core/auth/auth_account_cache.dart';
import 'package:flixie_app/core/auth/auth_prefetch_coordinator.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/data/show_service.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/features/watchlist/data/watchlist_data_service.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watchlist_opportunity_controller.dart';
import 'package:flixie_app/features/watchlist/models/watchlist_opportunity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response response(Object body) => http.Response(jsonEncode(body), 200,
    headers: {'content-type': 'application/json'});

const empty = {'stream': [], 'buy': [], 'rent': []};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    MovieCacheService().clearCache();
    UserService.clearViewerProviders();
  });

  test('one mixed POST keeps colliding IDs separate and retries only unknowns',
      () async {
    final cache =
        AuthAccountCache(AuthPrefetchCoordinator(movieService: MovieService()));
    final requests = <http.Request>[];
    final pages = <List<dynamic>>[];
    const movie = {'mediaType': 'movie', 'id': 348};
    const show = {'mediaType': 'show', 'id': 348};
    const absent = {'mediaType': 'movie', 'id': 1};
    const unknown = {'mediaType': 'movie', 'id': 2};
    const broken = {'mediaType': 'show', 'id': 3};
    const subscription = {
      'id': 8,
      'providerName': 'Netflix',
      'availabilityType': 'flatrate'
    };
    const rental = {
      'id': 337,
      'providerName': 'Disney+',
      'availabilityType': 'rent'
    };
    Future<void> load() => cache.ensureWatchProviders(
        userId: 'viewer',
        region: 'GB',
        movieIds: [348, 1, 2, 348],
        showIds: [348, 3, 348],
        isCurrent: () => true,
        onChanged: () {});
    await http.runWithClient(() async {
      await load();
      expect(pages.single, [movie, absent, unknown, show, broken]);
      final films = cache.cachedWatchProvidersByMovieId;
      expect(films.keys, unorderedEquals([348, 1]));
      expect(films[348]!.single.isIncludedOffer, isTrue);
      expect(films[348]!.single.providerName, 'Netflix');
      expect(films[1], isEmpty);
      final shows = cache.cachedWatchProvidersByShowId;
      expect(shows.keys, [348]);
      expect(shows[348]!.single.id, 337);
      expect(shows[348]!.single.isIncludedOffer, isFalse);
      expect(shows[348]!.single.availabilityTypes, {'rent'});
      await load();
      expect(pages.last, [unknown, broken]);
      await load();
      expect(pages, hasLength(2));
      expect(cache.cachedWatchProvidersByMovieId[2], isEmpty);
      expect(cache.cachedWatchProvidersByShowId[3], isEmpty);
      // Detail pages can reuse the same region's confirmed results.
      expect((await MovieService().getMovieWatchProviders(348, 'GB')).single.id,
          8);
      expect(
          (await ShowService.getShowWatchProviders(348, 'GB')).single.id, 337);
      expect(
          requests.map((request) => request.method), ['GET', 'POST', 'POST']);
      cache.selectWatchProviderRegion('US');
      expect(cache.cachedWatchProvidersByMovieId, isEmpty);
      expect(cache.cachedWatchProvidersByShowId, isEmpty);
    },
        () => MockClient((request) async {
              requests.add(request);
              if (request.url.path == '/users/viewer/watch-providers') {
                return response({
                  'watchProviders': [subscription]
                });
              }
              expect(request.url.path, '/media/watch-providers/batch');
              final body = jsonDecode(request.body);
              expect(body['region'], 'GB');
              pages.add(body['titles']);
              return response({
                'region': 'GB',
                'items': pages.length == 1
                    ? [
                        {
                          ...show,
                          'providers': {
                            ...empty,
                            'rent': [rental]
                          }
                        },
                        {...unknown, 'providers': null},
                        {
                          ...broken,
                          'providers': {
                            ...empty,
                            'stream': [{}]
                          }
                        },
                        {...absent, 'providers': empty},
                        {
                          ...movie,
                          'providers': {
                            ...empty,
                            'stream': [subscription]
                          }
                        },
                        {...movie, 'id': 999, 'providers': empty},
                      ]
                    : [
                        for (final item in [unknown, broken])
                          {...item, 'providers': empty}
                      ]
              });
            }));
  });

  test(
      'a different region or a missing offer never becomes a negative cache hit',
      () async {
    final coordinator = AuthPrefetchCoordinator(movieService: MovieService());
    var pages = 0;
    await http.runWithClient(() async {
      for (var i = 0; i < 3; i++) {
        final result = await coordinator.fetchWatchProviders('viewer', [552],
            region: 'GB');
        expect(result.providersByMovieId.containsKey(552), i == 2);
      }
      expect(pages, 3);
    },
        () => MockClient((request) async {
              if (request.method == 'GET') {
                return response({'watchProviders': []});
              }
              pages++;
              return response({
                'region': pages == 1 ? 'US' : 'GB',
                'items': [
                  if (pages != 2)
                    {'mediaType': 'movie', 'id': 552, 'providers': empty}
                ]
              });
            }));
  });

  test('opportunities send 25 films per POST and keep partial results unknown',
      () async {
    final controller = WatchlistOpportunityController();
    addTearDown(controller.dispose);
    final pages = <List<int>>[];
    await http.runWithClient(() async {
      controller.sync('viewer', List.generate(300, (i) => i + 1), 'GB', [8]);
      await controller.ensureLoaded();
      expect(pages.map((ids) => ids.length), List.filled(12, 25));
      expect(pages.expand((ids) => ids), List.generate(300, (i) => i + 1));
      expect(controller.count(WatchlistOpportunityKind.onServices), '299+');
      expect(controller.count(WatchlistOpportunityKind.cinema), '0');
    },
        () => MockClient((request) async {
              expect(request.method, 'POST');
              expect(request.url.path, '/users/me/watchlist-opportunities');
              final ids =
                  (jsonDecode(request.body)['movieIds'] as List).cast<int>();
              pages.add(ids);
              return response({
                'region': 'GB',
                'servicesConfigured': true,
                'items': [
                  for (final id in ids)
                    {
                      'movieId': id,
                      'onServices': id == 1 ? null : true,
                      'providers': id == 1 ? [] : ['Netflix'],
                      'recentProviders': [],
                      'cinemaChecked': true,
                      'cinemaDate': null
                    }
                ]
              });
            }));
  });

  test(
      'clear sends only confirmed IDs and accepts only a complete disjoint receipt',
      () async {
    const service = WatchlistDataService();
    final receipts = [
      {
        'removedMovieIds': [348],
        'skippedMovieIds': [557]
      },
      {
        'removedMovieIds': [348],
        'skippedMovieIds': []
      },
      {
        'removedMovieIds': [348, 557],
        'skippedMovieIds': [557]
      },
      {
        'removedMovieIds': [348, 999],
        'skippedMovieIds': [557]
      },
      {
        'removedMovieIds': ['348'],
        'skippedMovieIds': [557]
      },
    ];
    final requests = <http.Request>[];
    await http.runWithClient(() async {
      final result = await service.clearWatched([348, 557]);
      expect(result.removed, {348});
      expect(result.skipped, {557});
      for (final _ in receipts.skip(1)) {
        await expectLater(
            service.clearWatched([348, 557]), throwsFormatException);
      }
      expect(requests.length, receipts.length);
      for (final request in requests) {
        expect(request.method, 'POST');
        expect(request.url.path, '/users/me/watchlist/clear-watched');
        expect(jsonDecode(request.body), {
          'movieIds': [348, 557]
        });
      }
    },
        () => MockClient((request) async {
              requests.add(request);
              return response(receipts[requests.length - 1]);
            }));
  });
}
