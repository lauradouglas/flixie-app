import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/watchlist/data/watchlist_opportunity_service.dart';
import 'package:flixie_app/features/watchlist/models/watchlist_opportunity.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watchlist_opportunity_controller.dart';

class FakeOpportunities extends WatchlistOpportunityService {
  final batches = <List<int>>[];
  Completer<WatchlistOpportunityBatch>? gate;
  bool fail = false;
  @override
  Future<WatchlistOpportunityBatch> load(List<int> ids) async {
    batches.add(ids);
    if (gate != null) return gate!.future;
    if (fail) throw StateError('offline');
    return WatchlistOpportunityBatch([
      for (final id in ids)
        WatchlistOpportunity(
            movieId: id,
            onServices: id.isOdd,
            providers: id.isOdd ? ['Disney+'] : [],
            recentProviders: id == 1 ? ['Disney+'] : [],
            cinemaDate: id == 2 ? '2026-11-01' : null,
            cinemaChecked: true)
    ], 'GB', true);
  }
}

void main() {
  test(
      'checks are bounded, counts are known matches and settings reset old results',
      () async {
    final service = FakeOpportunities();
    final controller = WatchlistOpportunityController(service: service);
    controller.sync('viewer', List.generate(11, (i) => i + 1), 'GB', [337]);
    await controller.ensureLoaded();
    await Future<void>.delayed(Duration.zero);
    expect(service.batches.map((b) => b.length), [4, 4, 3]);
    expect(controller.count(WatchlistOpportunityKind.onServices), '6');
    expect(controller.matching(WatchlistOpportunityKind.cinema), {2});
    expect(controller.matching(WatchlistOpportunityKind.newOnServices), {1});
    controller.sync('viewer', [1, 2], 'US', [8]);
    expect(controller.items, isEmpty);
    controller.dispose();
  });
  test(
      'failed checks keep partial counts honest and retry restores exact counts',
      () async {
    final service = FakeOpportunities()..fail = true;
    final controller = WatchlistOpportunityController(service: service);
    controller.sync('viewer', [1, 2], 'GB', [337]);
    await controller.ensureLoaded();
    await Future<void>.delayed(Duration.zero);
    expect(controller.count(WatchlistOpportunityKind.onServices), '…');
    expect(controller.complete(WatchlistOpportunityKind.onServices), isFalse);
    service.fail = false;
    await controller.refresh();
    expect(controller.count(WatchlistOpportunityKind.onServices), '1');
    controller.dispose();
  });
  test(
      'old account response cannot restore another viewer’s saved-film matches',
      () async {
    final service = FakeOpportunities()..gate = Completer();
    final controller = WatchlistOpportunityController(service: service);
    controller.sync('first', [1], 'GB', [337]);
    unawaited(controller.ensureLoaded());
    await Future<void>.delayed(Duration.zero);
    controller.sync(null, [], 'GB', []);
    service.gate!.complete(const WatchlistOpportunityBatch(
        [WatchlistOpportunity(movieId: 1, onServices: true)], 'GB', true));
    await Future<void>.delayed(Duration.zero);
    expect(controller.items, isEmpty);
    controller.dispose();
  });

  test(
      'opening and resume defer all full-list checks until explicitly requested',
      () async {
    final service = FakeOpportunities();
    final controller = WatchlistOpportunityController(service: service);
    controller.sync('viewer', List.generate(100, (i) => i + 1), 'GB', [337]);
    await Future<void>.delayed(Duration.zero);
    await controller.refreshIfRequested();
    expect(service.batches, isEmpty);
    expect(controller.requested, isFalse);
    expect(controller.complete(WatchlistOpportunityKind.cinema), isFalse);
    await controller.ensureLoaded();
    expect(service.batches, hasLength(25));
    await controller.ensureLoaded();
    expect(service.batches, hasLength(25),
        reason: 'Other shortcuts reuse this scan');
    controller.sync('other', [348], 'GB', [337]);
    await Future<void>.delayed(Duration.zero);
    expect(controller.items, isEmpty);
    expect(controller.requested, isFalse);
    expect(service.batches, hasLength(25));
    controller.dispose();
  });
}
