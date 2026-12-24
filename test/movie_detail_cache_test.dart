import 'dart:convert';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/models/movie_credits.dart';
import 'package:flixie_app/models/review.dart';

void main() {
  test('a late credit preview never replaces a complete cast', () async {
    final service = MovieService()..clearCache();
    addTearDown(service.clearCache);
    final preview = Completer<http.Response>();
    final views = <String?>[];
    await http.runWithClient(() async {
      final loading = service.getMovieCredits(101, preview: true);
      await Future<void>.delayed(Duration.zero);
      final full = await service.getMovieCredits(101);
      expect(full.castMembers.last.id, 45);
      preview.complete(http.Response(
          '{"hasMoreCast":true,"cast":[{"id":1}],"crew":[]}', 200));
      expect((await loading).hasMoreCast, isTrue);
      expect((await service.getMovieCredits(101)).castMembers.last.id, 45);
      expect(
          (await service.getMovieCredits(101, preview: true))
              .castMembers
              .last
              .id,
          45);
      expect(views, ['detail', null]);
    },
        () => MockClient((request) async {
              final view = request.url.queryParameters['view'];
              views.add(view);
              if (view == 'detail') return preview.future;
              return http.Response(
                  '{"castMembers":[{"id":1},{"id":45}],"crewMembers":[]}', 200);
            }));
  });

  test('post-watch score refresh preserves credits, recommendations and offers',
      () {
    final cache = MovieCacheService();
    addTearDown(cache.clearCache);
    cache.cacheMovie(const Movie(id: 348, title: 'Alien'));
    cache.cacheCredits(
        348, const MovieCredits(castMembers: [], crewMembers: []));
    cache.cacheRecommendations(348, []);
    cache.cacheWatchProviders(348, 'GB', []);
    final before = cache.revision;
    MovieService().evictMovieCore(348);
    expect(cache.revision, greaterThan(before));
    expect(cache.getMovie(348), isNull);
    expect(cache.getCredits(348), isNotNull);
    expect(cache.getRecommendations(348), isNotNull);
    expect(cache.getWatchProviders(348, 'GB'), isNotNull);
  });

  test(
      'a long browsing session retains recently viewed titles within all bounds',
      () {
    var now = DateTime(2026, 12, 21, 23, 59);
    final cache = MovieCacheService.withClock(() => now);
    for (var id = 1; id <= 310; id++) {
      cache.cacheMovie(Movie(id: id, title: 'Movie $id'));
      cache.cacheRecommendations(id, []);
      cache.cacheCredits(
          id, const MovieCredits(castMembers: [], crewMembers: []));
      cache.cacheWatchProviders(id, 'GB', []);
      cache.cacheTrendingMovies('$id', []);
      if (id % 50 == 0) expect(cache.getMovie(1), isNotNull);
    }
    expect(cache.getCacheStats(), {
      'movies': 150,
      'credits': 100,
      'recommendations': 100,
      'trending': 16,
      'watchProviders': 300,
      'total': 666,
    });
    expect(cache.getMovie(161), isNull);
    expect(cache.getMovie(1)?.title, 'Movie 1');
    now = now.add(const Duration(minutes: 2));
    expect(cache.getMovie(1), isNull);
    expect(cache.getStaleCachedMovie(1)?.title, 'Movie 1');
    cache.evictMovie(1);
    expect(cache.getStaleCachedMovie(1), isNull);
  });

  test(
      'refresh starts a new HTTP read and an old completion cannot repopulate metadata',
      () async {
    final service = MovieService();
    service.clearCache();
    addTearDown(service.clearCache);
    final pending = <Completer<http.Response>>[];
    await http.runWithClient(() async {
      final old = service.getMovieById(1);
      await Future<void>.delayed(Duration.zero);
      service.evictMovie(1);
      final fresh = service.getMovieById(1);
      await Future<void>.delayed(Duration.zero);
      expect(pending.length, 2);
      pending[1].complete(http.Response(
          jsonEncode({'id': 1, 'title': 'Fresh', 'runtime': 117}), 200));
      await fresh;
      pending[0].complete(http.Response(
          jsonEncode({'id': 1, 'title': 'Old', 'runtime': 117}), 200));
      await old;
      expect((await service.getMovieById(1)).title, 'Fresh');
    },
        () => MockClient((request) {
              final response = Completer<http.Response>();
              pending.add(response);
              return response.future;
            }));
  });

  test('metadata is shared; review reactions are fetched for each viewer',
      () async {
    final service = MovieService();
    service.clearCache();
    addTearDown(service.clearCache);
    final requests = <Uri>[];
    await http.runWithClient(() async {
      await service.getMovieById(1, userId: 'a');
      await service.getMovieById(1, userId: 'b');
      await service.getMovieReviews(1, userId: 'a');
      await service.getMovieReviews(1, userId: 'b');
    },
        () => MockClient((request) async {
              requests.add(request.url);
              return http.Response(
                  jsonEncode(request.url.path.startsWith('/movies')
                      ? {'id': 1, 'title': 'Shared film', 'runtime': 117}
                      : []),
                  200,
                  headers: {'content-type': 'application/json'});
            }));
    expect(requests.length, 3);
    expect(requests.first.queryParameters,
        {'includeReviews': 'false', 'includeTmdbRating': 'true'});
    expect(requests[1].queryParameters['userId'], 'a');
    expect(requests[2].queryParameters['userId'], 'b');
    final cache = MovieCacheService();
    cache.cacheMovie(Movie(id: 1, title: 'Shared film', reviews: [
      Review.fromJson({'id': 'personal', 'myReaction': 'LOVE'})
    ]));
    expect(cache.getMovie(1)!.reviews, isEmpty);
    cache.cacheWatchProviders(1, 'GB', []);
    cache.cacheWatchProviders(1, 'US', []);
    service.evictMovie(1);
    expect(cache.getWatchProviders(1, 'GB'), isNull);
    expect(cache.getWatchProviders(1, 'US'), isNull);
  });
}
