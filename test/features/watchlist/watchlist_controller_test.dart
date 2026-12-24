import 'package:flixie_app/features/watchlist/models/watchlist_filters.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/watchlist/data/watchlist_data_service.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watchlist_controller.dart';
import 'package:flixie_app/models/friend_recommendation.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../support/watchlist_auth.dart';

class FixtureAuth extends TestAuth {
  String owner = 'fixture-robin';
  bool includeShow = false;

  @override
  User get dbUser => super.dbUser.copyWith(
        id: owner,
        showWatchlist: includeShow
            ? [
                {
                  'showId': 1,
                  'show': {
                    'id': 1,
                    'title': 'Vision Quest',
                    'posterPath': '/fixture.jpg',
                    'firstAirDate': '2020-01-01',
                    'numberOfSeasons': 1,
                    'episodeRuntime': 40,
                    'genres': ['Drama']
                  }
                }
              ]
            : [],
        movieWatchlist: ids.map((id) {
          final title = switch (id) {
            1 => 'The Odyssey',
            2 => 'Alien',
            3 => 'Spider-Man',
            _ => 'Fixture film $id',
          };
          return WatchlistMovie(
            id: '$owner-$id',
            userId: owner,
            movieId: id,
            movie: WatchlistMovieDetails(
                id: id,
                title: title,
                runtime: id == 2 ? 117 : 160,
                genres: const ['Science Fiction'],
                releaseDate: '2020-01-01'),
          );
        }).toList(),
      );
}

class FixtureData extends WatchlistDataService {
  final catalogues = <String>[];
  final fits = <List<int>>[];
  Completer<void>? fitGate;

  @override
  Future<dynamic> getExperienceFits(
      {required Map<String, dynamic> body}) async {
    final titles = (body['titles'] as List).cast<Map<String, dynamic>>();
    fits.add([for (final title in titles) title['id'] as int]);
    await fitGate?.future;
    return {
      'results': [
        for (final title in titles)
          {
            ...title,
            'eligible': true,
            if (title['id'] == 1) 'unknownAvoids': ['violence'],
          }
      ]
    };
  }

  Completer<Set<int>>? availabilityGate;
  bool availabilityFails = false;
  @override
  Future<Set<int>> getNewlyAvailableMovies(String date) async {
    if (availabilityFails) throw StateError('fixture failure');
    return availabilityGate?.future ?? Future.value({1, 3, 999});
  }

  final requests = <List<int>>[];
  Completer<void>? gate;

  @override
  Future<List<WatchProvider>> getSavedProviders(String userId) async {
    catalogues.add(userId);
    return [];
  }

  @override
  Future<Map<int, FriendRecommendationResponse>> getMovieFriends(
    Iterable<int> ids, {
    required bool Function() isCurrent,
    required void Function(Map<int, FriendRecommendationResponse>) onProgress,
  }) async {
    final batch = ids.toList();
    requests.add(batch);
    await gate?.future;
    final result = {
      for (final id in batch)
        id: const FriendRecommendationResponse(
          recommendPercent: 100,
          friendCount: 1,
          recommendedCount: 1,
          friends: [
            FriendRecommendationItem(
                userId: 'fixture-sam',
                username: 'Sam',
                recommends: true,
                profileBadges: ['founder'])
          ],
        ),
    };
    // Deliberately publish even when cancelled: the controller must reject it.
    onProgress(result);
    return result;
  }

  @override
  Future<Map<int, FriendRecommendationResponse>> getShowFriends(
    Iterable<int> ids, {
    required bool Function() isCurrent,
    required void Function(Map<int, FriendRecommendationResponse>) onProgress,
  }) async =>
      {};
}

Future<void> drain() => Future<void>.delayed(Duration.zero);

void main() {
  group('Watchlist controller', () {
    late FixtureAuth auth;
    late FixtureData data;
    late WatchlistController controller;
    late List<VoidCallback> frames;

    setUp(() {
      auth = FixtureAuth()..ids = [1, 2, 3];
      data = FixtureData();
      frames = [];
      controller = WatchlistController(
          auth: auth, service: data, scheduleAfterFrame: frames.add)
        ..loadWatchlist();
    });
    tearDown(() {
      controller.dispose();
      auth.dispose();
    });

    test('preview counts combine draft controls with live filters and search',
        () {
      final draft = controller.filters..maxRuntime = 120;
      expect(controller.previewFilterCount(draft), 1);
      expect(controller.visibleItems, hasLength(3));
      controller.setSearchQuery('Odyssey');
      expect(controller.previewFilterCount(draft), 0);
      expect(controller.visibleItems, hasLength(1));
      controller.setSearchQuery('');
      controller.updateFilters((f) => f.opportunityMovieIds = {2, 3});
      expect(controller.previewFilterCount(draft), 1);
      controller.updateFilters((f) => f.applySortAndFilter(draft));
      expect(controller.visibleItems, hasLength(1));
      expect(controller.filters.opportunityMovieIds, {2, 3});
      expect(data.requests, isEmpty);
    });

    test('search, time and clear project the library without making requests',
        () {
      controller.setSearchQuery('ALI');
      expect(
          controller.visibleItems
              .whereType<WatchlistMovie>()
              .map((item) => item.movieId),
          [2]);
      controller.setSearchQuery('');
      controller.updateFilters((filters) => filters.maxRuntime = 120);
      expect(
          controller.visibleItems
              .whereType<WatchlistMovie>()
              .map((item) => item.movieId),
          [2]);
      controller.clearFilters();
      expect(controller.visibleItems, hasLength(3));
      expect(data.requests, isEmpty);
      expect(controller.allWatchlist, hasLength(3));
    });

    test(
        'dated availability intersects saved films and unticking restores the full watchlist',
        () async {
      await controller.setAvailabilityDate('2026-10-24');
      expect(
          controller.visibleItems
              .whereType<WatchlistMovie>()
              .map((m) => m.movieId),
          [1, 3]);
      controller.setNewlyAvailableOnly(false);
      expect(controller.visibleItems, hasLength(3));
      controller.setNewlyAvailableOnly(true);
      expect(controller.visibleItems, hasLength(2));
      final snapshot = controller.filters;
      snapshot.availableMovieIds!.clear();
      expect(controller.visibleItems, hasLength(2));
      controller.clearFilters();
      expect(controller.visibleItems, hasLength(3));
    });

    test(
        'loading and failure do not expose the full watchlist as availability matches',
        () async {
      data.availabilityGate = Completer<Set<int>>();
      final loading = controller.setAvailabilityDate('2026-10-24');
      expect(controller.visibleItems, isEmpty);
      expect(controller.loadingAvailability, isTrue);
      controller.setNewlyAvailableOnly(false);
      data.availabilityGate!.complete({1});
      await loading;
      expect(controller.visibleItems, hasLength(3),
          reason: 'late results must not retoggle the filter');
      data.availabilityFails = true;
      await controller.setAvailabilityDate('2026-10-23');
      expect(controller.visibleItems, isEmpty);
      expect(controller.availabilityError, isNotNull);
      controller.setNewlyAvailableOnly(false);
      expect(controller.visibleItems, hasLength(3));
    });

    test('dated results cannot cross accounts or override a newer date',
        () async {
      final first = Completer<Set<int>>();
      data.availabilityGate = first;
      final old = controller.setAvailabilityDate('2026-10-23');
      final second = Completer<Set<int>>();
      data.availabilityGate = second;
      auth.owner = 'fixture-ellie';
      controller.onUserChanged();
      expect(controller.visibleItems, isEmpty);
      first.complete({2});
      await old;
      expect(controller.visibleItems, isEmpty);
      second.complete({3});
      await drain();
      expect(
          controller.visibleItems
              .whereType<WatchlistMovie>()
              .map((m) => m.movieId),
          [3]);
      await controller.setAvailabilityDate(null);
      expect(controller.visibleItems, hasLength(3));
    });

    test('movie availability excludes a show with the same numeric ID',
        () async {
      auth.includeShow = true;
      controller.loadWatchlist();
      expect(controller.visibleItems, hasLength(4));
      await controller.setAvailabilityDate('2026-10-24');
      expect(controller.visibleItems, hasLength(2));
      expect(controller.visibleItems.every((item) => item is WatchlistMovie),
          isTrue);
      controller.setNewlyAvailableOnly(false);
      expect(controller.visibleItems, hasLength(4));
    });

    test('filter snapshots and library collections cannot mutate owned state',
        () {
      final snapshot = controller.filters;
      snapshot.media = 2;
      snapshot.avoid.add('violence');
      expect(controller.filters.media, 0);
      expect(controller.filters.avoid, isEmpty);
      expect(() => controller.allWatchlist.clear(), throwsUnsupportedError);
      expect(
          () => controller.movieWatchProviders.clear(), throwsUnsupportedError);
      WatchlistFilters? draft;
      controller.updateFilters((filters) {
        draft = filters;
        filters.sort = 'titleAsc';
      });
      draft!.media = 2;
      expect(controller.filters.media, 0);
      expect(
          controller.visibleItems
              .whereType<WatchlistMovie>()
              .map((item) => item.movie!.title),
          ['Alien', 'Spider-Man', 'The Odyssey']);
    });

    Future<void> runView() async {
      controller.prepareEnrichment(controller.visibleItems);
      while (frames.isNotEmpty) {
        frames.removeAt(0)();
      }
      await drain();
    }

    test('local filters narrow both remote checks before results exist',
        () async {
      auth.ids = List.generate(300, (i) => i + 1);
      auth.includeShow = true;
      controller.loadWatchlist();
      controller.updateFilters((f) => f
        ..friendsOnly = true
        ..servicesOnly = true
        ..genre = 'Science Fiction'
        ..maxRuntime = 120);
      expect(controller.visibleItems, isEmpty);
      expect(controller.missingProviderResults, isTrue);
      expect(controller.missingFriendResults, isTrue);
      await runView();
      expect(auth.providerRequests.single, [2]);
      expect(data.requests.single, [2]);
      expect(auth.showProviderRequests, isEmpty);
      expect(controller.missingProviderResults, isFalse);
      expect(controller.missingFriendResults, isFalse);

      controller.setSearchQuery('Odyssey');
      await runView();
      expect(auth.providerRequests, hasLength(1));
      expect(data.requests, hasLength(1));
      controller.updateFilters((f) => f.maxRuntime = null);
      await runView();
      expect(auth.providerRequests.last, [1]);
      expect(data.requests.last, [1]);

      controller.setSearchQuery('');
      await runView();
      expect(auth.providerRequests.expand((batch) => batch),
          unorderedEquals(auth.ids));
      expect(data.requests.expand((batch) => batch), unorderedEquals(auth.ids));
      expect(auth.showProviderRequests, isEmpty);
      expect(data.catalogues, [auth.owner]);
    });

    test('opportunity and media switches use the active titles for retries',
        () async {
      auth.includeShow = true;
      controller.loadWatchlist();
      controller.updateFilters((f) => f
        ..tab = 1
        ..opportunityMovieIds = {1});
      await runView();
      expect(auth.providerRequests.single, [1]);
      expect(controller.missingProviderResults, isFalse);
      controller.updateFilters((f) => f.opportunityMovieIds = {2});
      await runView();
      expect(auth.providerRequests.last, [2]);
      expect(auth.showProviderRequests, isEmpty);

      controller.updateFilters((f) => f
        ..opportunityMovieIds = null
        ..media = 2
        ..friendsOnly = true);
      await runView();
      expect(auth.showProviderRequests, [1]);
      expect(controller.missingProviderResults, isFalse);
      // The fixture omits show friends. Movie 1 cannot satisfy show 1.
      expect(controller.missingFriendResults, isTrue);
      controller.setSearchQuery('Alien');
      await runView();
      expect(controller.missingFriendResults, isFalse);
    });

    test(
        'services check 300 films once, share a catalogue with shows and only fetch additions',
        () async {
      auth.ids = List.generate(300, (i) => i + 1);
      auth.includeShow = true;
      controller.loadWatchlist();
      controller.updateFilters((f) => f.servicesOnly = true);
      await runView();
      await runView();
      expect(auth.providerRequests, hasLength(12));
      expect(auth.providerRequests.expand((page) => page),
          orderedEquals(auth.ids));
      expect(auth.showProviderRequests, [1]);
      expect(data.catalogues, [auth.owner]);
      expect(data.requests, isEmpty, reason: 'No visible cards need friends');
      expect(controller.hasPendingEnrichment, isFalse);

      auth.ids = [...auth.ids, 301];
      controller.onUserChanged();
      await runView();
      expect(auth.providerRequests, hasLength(13));
      expect(auth.providerRequests.last, [301]);
      expect(data.catalogues, hasLength(1));
      expect(auth.showProviderRequests, [1]);
      auth.owner = 'new-owner';
      auth.ids = [301];
      controller.onUserChanged();
      await runView();
      expect(data.catalogues, ['fixture-robin', 'new-owner']);
      expect(auth.showProviderRequests, [1, 1]);
    });

    test(
        'friends filter avoids offscreen provider reads and still enriches visible cards',
        () async {
      auth.ids = List.generate(300, (i) => i + 1);
      controller.loadWatchlist();
      controller.updateFilters((f) => f.friendsOnly = true);
      await runView();
      expect(data.requests.expand((batch) => batch), orderedEquals(auth.ids));
      expect(auth.providerRequests, isEmpty);
      expect(data.catalogues, isEmpty);
      controller.scheduleEnrichment(controller.allWatchlist.take(20));
      await runView();
      expect(auth.providerRequests.single, auth.ids.take(20));
      expect(data.requests, hasLength(15));
      expect(controller.completedEnrichment, hasLength(20));
    });

    test('experience fit checks run in pairs and edits only check new titles',
        () async {
      auth.ids = List.generate(60, (i) => i + 1);
      controller.loadWatchlist();
      final gate = data.fitGate = Completer<void>();
      controller.updateFilters((f) => f.findingToday = true);
      await drain();
      expect(data.fits.map((e) => e.length), [25, 25]);
      gate.complete();
      await drain();
      expect(data.fits.map((e) => e.length), [25, 25, 10]);
      expect(controller.visibleItems, hasLength(60));
      expect(controller.hasUncheckedExclusions, isTrue);
      controller.removeMovies({1});
      await drain();
      expect(data.fits, hasLength(3));
      expect(controller.hasUncheckedExclusions, isFalse);
      controller.addMovie(const WatchlistMovie(
          id: 'a',
          userId: 'fixture-robin',
          movieId: 348,
          movie: WatchlistMovieDetails(id: 348, title: 'Alien')));
      await drain();
      expect(data.fits.last, [348]);
      expect(controller.visibleItems, hasLength(60));
      controller.updateFilters((f) => f.request = 'funny');
      await drain();
      expect(data.fits, hasLength(7));
    });

    test('queued work from a previous viewer never starts', () async {
      controller.prepareEnrichment(controller.visibleItems);
      auth.owner = 'fixture-jules';
      auth.ids = [2];
      controller.onUserChanged();
      for (final frame in List.of(frames)) {
        frame();
      }
      await drain();
      expect(data.requests, isEmpty);
      expect(auth.providerRequests, isEmpty);
      expect(controller.allWatchlist.single.userId, 'fixture-jules');
    });

    test('late friend responses cannot repaint a newly selected account',
        () async {
      data.gate = Completer<void>();
      controller.prepareEnrichment(controller.visibleItems);
      frames.removeAt(0)();
      await drain();
      expect(data.requests.single, [1, 2, 3]);
      auth.owner = 'fixture-jules';
      auth.ids = [2];
      controller.onUserChanged();
      data.gate!.complete();
      await drain();
      expect(controller.recommendationsByMovieId, isEmpty);
      expect(controller.completedEnrichment, isEmpty);
      expect(controller.allWatchlist.single.userId, 'fixture-jules');
    });

    test('duplicate visible pages share bounded enrichment work', () async {
      auth.ids = List.generate(45, (index) => index + 1);
      controller.loadWatchlist();
      final items = controller.visibleItems;
      controller.scheduleEnrichment(items);
      controller.scheduleEnrichment(items);
      expect(frames, hasLength(1));
      frames.removeAt(0)();
      await drain();
      expect(data.requests.map((batch) => batch.length), [20, 20, 5]);
      expect(data.requests.expand((batch) => batch).toSet(), hasLength(45));
      expect(controller.completedEnrichment, hasLength(45));
      expect(controller.recommendationsByMovieId[1]!.single.profileBadges,
          ['founder']);
    });

    test('disposing during a request discards progress without notifying',
        () async {
      data.gate = Completer<void>();
      controller.prepareEnrichment(controller.visibleItems);
      frames.removeAt(0)();
      await drain();
      var notifications = 0;
      controller.addListener(() => notifications++);
      controller.dispose();
      data.gate!.complete();
      await drain();
      expect(notifications, 0);
      expect(controller.recommendationsByMovieId, isEmpty);
      // The group teardown disposes its replacement rather than the old owner.
      controller = WatchlistController(
          auth: auth, service: data, scheduleAfterFrame: frames.add);
    });
  });
}
