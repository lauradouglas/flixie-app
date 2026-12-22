import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/home/data/home_watchlist_data_service.dart';
import 'package:flixie_app/features/home/models/home_watchlist_pick.dart';
import 'package:flixie_app/features/home/presentation/controllers/home_watchlist_controller.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../support/film_guidance_fixture.dart';

class HeldAvailability extends HomeWatchlistDataService {
  final reads = <({
    List<int> ids,
    String region,
    Completer<HomeWatchlistEvidence> result
  })>[];
  @override
  Future<HomeAvailability> load(
      String owner, String region, List<int> ids) async {
    final result = Completer<HomeWatchlistEvidence>();
    reads.add((ids: ids, region: region, result: result));
    final row = await result.future;
    return (providers: {1}, evidence: {for (final id in ids) id: row});
  }
}

final available = HomeWatchlistEvidence(offers: [
  WatchProvider.fromJson(
      {'id': 1, 'providerName': 'Fixture player', 'availabilityType': 'free'})
], releases: const []);

void main() {
  testWidgets('one batch publishes only the three confirmed picks', (t) async {
    final service = HeldAvailability();
    final controller = HomeWatchlistController(service: service);
    addTearDown(controller.dispose);
    final user = guideUser('casey').copyWith(movieWatchlist: [
      for (var id = 1; id <= 4; id++)
        WatchlistMovie(
            id: 'saved-$id',
            userId: 'casey',
            movieId: id,
            movie: WatchlistMovieDetails(id: id, title: 'Film $id')),
    ]);
    controller.sync(user, {1});
    await t.pump();
    expect(service.reads.single.ids, [1, 2, 3, 4]);
    service.reads.first.result.complete(available);
    await t.pump();
    expect(controller.picks.map((p) => p.movie.id), [1, 2, 3]);
    expect(controller.loading, false);
    controller.sync(null, null);
    expect(controller.picks, isEmpty);
    for (final read
        in service.reads.where((read) => !read.result.isCompleted)) {
      read.result.complete(available);
    }
    await t.pump();
    expect(controller.picks, isEmpty);
  });

  testWidgets('repeated pulls share a pending saved film lookup', (t) async {
    final service = HeldAvailability();
    final controller = HomeWatchlistController(service: service);
    addTearDown(controller.dispose);
    controller.sync(guideUser('casey'), {1});
    await t.pump();
    final pull = controller.refresh();
    final next = controller.refresh();
    final count = service.reads.length;
    for (final read in service.reads) {
      read.result.complete(available);
    }
    await t.pump();
    await Future.wait([pull, next]);
    expect(count, 1);
    expect(controller.picks.single.movie.id, 348);
  });

  testWidgets('account and region changes reject stale availability',
      (t) async {
    final service = HeldAvailability();
    final controller = HomeWatchlistController(service: service);
    addTearDown(controller.dispose);
    final user = guideUser('casey');
    controller.sync(user, {1});
    await t.pump();
    expect(service.reads.single.region, 'GB');
    controller.sync(user.copyWith(country: {'isoCode': 'US'}), {1});
    expect(controller.picks, isEmpty);
    await t.pump();
    expect(service.reads.last.region, 'US');
    service.reads.first.result.complete(available);
    await t.pump();
    expect(controller.picks, isEmpty);
    service.reads.last.result
        .complete(const HomeWatchlistEvidence(offers: [], releases: []));
    await t.pump();
    expect(controller.picks, isEmpty);
    expect(controller.checked, true);
    controller.sync(guideUser('other'), {1});
    await t.pump();
    controller.sync(null, null);
    service.reads.last.result.complete(available);
    await t.pump();
    expect(controller.picks, isEmpty);
  });

  testWidgets(
      'refresh retains valid posters; removal and preferences clear them',
      (t) async {
    final service = HeldAvailability();
    final controller = HomeWatchlistController(service: service);
    addTearDown(controller.dispose);
    final user = guideUser('casey');
    controller.sync(user, {1});
    await t.pump();
    service.reads.last.result.complete(available);
    await t.pump();
    expect(controller.picks.single.movie.title, 'Alien');
    controller.sync(user, {1});
    expect(controller.picks.single.movie.title, 'Alien');
    await t.pump();
    expect(service.reads, hasLength(1));
    controller.sync(user, {8});
    expect(controller.picks, isEmpty);
    await t.pump();
    controller.sync(user.copyWith(movieWatchlist: <WatchlistMovie>[]), {8});
    for (final read in service.reads.where((r) => !r.result.isCompleted)) {
      read.result.complete(available);
    }
    await t.pump();
    expect(controller.picks, isEmpty);
    expect(controller.loading, false);
  });

  testWidgets('a stalled lookup leaves loading and can be refreshed',
      (t) async {
    final service = HeldAvailability();
    final controller = HomeWatchlistController(service: service);
    controller.sync(guideUser('casey'), {1});
    await t.pump();
    expect(controller.loading, true);
    await t.pump(const Duration(seconds: 8));
    expect(controller.loading, false);
    expect(controller.checked, true);
    service.reads.single.result.complete(available);
    await t.pump();
    expect(controller.picks, isEmpty);
    final retry = controller.refresh();
    service.reads.last.result.complete(available);
    await t.pump();
    await retry;
    expect(controller.picks.single.movie.id, 348);
    controller.dispose();
  });

  testWidgets('one request covers at most 24 candidates', (t) async {
    final service = HeldAvailability();
    final controller = HomeWatchlistController(service: service);
    addTearDown(controller.dispose);
    final user = guideUser('casey').copyWith(movieWatchlist: [
      for (var id = 1; id <= 30; id++)
        WatchlistMovie(
            id: 'saved-$id',
            userId: 'casey',
            movieId: id,
            movie: WatchlistMovieDetails(id: id, title: 'Fixture $id')),
    ]);
    controller.sync(user, {1});
    await t.pump();
    expect(service.reads.single.ids, hasLength(24));
    service.reads.single.result.complete(available);
    await t.pump();
    expect(service.reads, hasLength(1));
    expect(controller.checked, true);
    expect(controller.picks.length, 3);
  });

  testWidgets('offstage reads do not publish and resume checks on return',
      (t) async {
    final service = HeldAvailability();
    final controller = HomeWatchlistController(service: service);
    addTearDown(controller.dispose);
    controller.sync(guideUser('casey'), {1});
    await t.pump();
    controller.setActive(false);
    service.reads.single.result.complete(available);
    await t.pump();
    expect(controller.picks, isEmpty);
    controller.setActive(true);
    await t.pump();
    service.reads.last.result.complete(available);
    await t.pump();
    expect(controller.picks.single.movie.id, 348);
  });
}
