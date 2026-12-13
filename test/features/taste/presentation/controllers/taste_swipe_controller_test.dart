import 'dart:async';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/taste/presentation/controllers/taste_swipe_controller.dart';
import 'package:flixie_app/features/taste/models/discovery_film.dart';
import '../../support/taste_swipe_fixture.dart';

void main() {
  Future<MovieWatchEntry?> watch(TasteSwipeController c, {double? rating}) =>
      c.logWatch(discoveryFilms[c.index].movieId,
          watchedAt: null,
          rating: rating,
          recommended: null,
          notes: null,
          watchedAtCinema: false);

  test(
      'watch-only save has no rating or assumed date and advances after receipt',
      () async {
    final service = SwipeMemoryService()
      ..watchGate = Completer<MovieWatchEntry>();
    final c = TasteSwipeController(
        userId: 'fixture', isCurrent: () => true, service: service);
    addTearDown(c.dispose);
    await c.load();
    final saving = watch(c);
    expect(c.index, 0);
    expect(c.canChoose, false);
    await expectLater(watch(c), throwsStateError);
    expect(service.watches, hasLength(1));
    expect(service.watches.single.request.rating, isNull);
    expect(service.watches.single.request.watchedAt, isNull);
    expect(service.watches.single.request.draftId, isNotEmpty);
    service.watchGate!.complete(const MovieWatchEntry(
        id: 'watch', userId: 'fixture', movieId: 965150, removed: false));
    await saving;
    expect(c.index, 1);
    expect(c.watchedCount, 1);
    expect(c.canUndo, false);
    expect(c.decisions, 0);
    expect(c.dirty, false);
    expect(service.calls, isEmpty);
  });

  test('Undo swipe preserves a later watch and replay skips that watched film',
      () async {
    final service = SwipeMemoryService();
    final c = TasteSwipeController(
        userId: 'fixture', isCurrent: () => true, service: service);
    addTearDown(c.dispose);
    await c.load();
    await c.choose(DiscoveryReaction.interested);
    await watch(c, rating: 8);
    expect(c.index, 2);
    expect(service.watches.single.request.rating, 8);
    await c.undo();
    expect(c.index, 0);
    expect(c.watchedCount, 1);
    expect(c.nextFilm!.movieId, discoveryFilms[2].movieId);
    await c.choose(DiscoveryReaction.skip);
    expect(c.index, 2);
    expect(service.watches, hasLength(1));
  });

  test('watch retry reuses draft ID; account change discards a late receipt',
      () async {
    var current = true;
    final service = SwipeMemoryService()..failWatch = true;
    final c = TasteSwipeController(
        userId: 'fixture', isCurrent: () => current, service: service);
    addTearDown(c.dispose);
    await c.load();
    await expectLater(watch(c), throwsStateError);
    expect(c.index, 0);
    expect(c.canChoose, true);
    final draftId = service.watches.single.request.draftId;
    service
      ..failWatch = false
      ..watchGate = Completer<MovieWatchEntry>();
    final retry = watch(c);
    expect(service.watches.last.request.draftId, draftId);
    expect(service.watches.last.user, 'fixture');
    current = false;
    service.watchGate!.complete(const MovieWatchEntry(
        id: 'late', userId: 'fixture', movieId: 965150, removed: false));
    expect(await retry, isNull);
    expect(c.watchedCount, 0);
    expect(c.index, 0);
    await expectLater(watch(c), throwsStateError);
    expect(service.watches, hasLength(2));
  });

  test('neutral Skip and its Undo make no save; early Finish remains optional',
      () async {
    final service = SwipeMemoryService();
    final c = TasteSwipeController(
        userId: 'fixture', isCurrent: () => true, service: service);
    addTearDown(c.dispose);
    await c.load();
    await c.choose(DiscoveryReaction.skip);
    expect(c.index, 1);
    expect(c.decisions, 0);
    expect(service.calls, isEmpty);
    await c.undo();
    expect(c.index, 0);
    expect(c.dirty, false);
    expect(service.calls, isEmpty);
    c.finish();
    expect(c.finished, true);
  });
  test(
      'saved swipe and durable Undo use revision receipts; repeated taps are serialized',
      () async {
    final service = SwipeMemoryService()..gate = Completer<DiscoveryReceipt>();
    final c = TasteSwipeController(
        userId: 'fixture', isCurrent: () => true, service: service);
    addTearDown(c.dispose);
    await c.load();
    final save = c.choose(DiscoveryReaction.interested);
    await c.choose(DiscoveryReaction.notForMe);
    expect(service.calls, hasLength(1));
    expect(c.index, 0);
    final operation = service.calls.single.operation;
    service.gate!.complete(DiscoveryReceipt(revision: operation));
    await save;
    expect(c.index, 1);
    expect(c.decisions, 1);
    service.gate = null;
    await c.undo();
    expect(service.calls.last.undo, true);
    expect(service.calls.last.expected, operation);
    expect(c.index, 0);
    await c.choose(DiscoveryReaction.notForMe);
    expect(service.calls.last.expected, service.calls[1].operation,
        reason: 're-swiping after Undo uses its new revision');
  });
  test('failure retains card; retry reuses operation ID and original actor',
      () async {
    final service = SwipeMemoryService()..fail = true;
    final c = TasteSwipeController(
        userId: 'fixture', isCurrent: () => true, service: service);
    addTearDown(c.dispose);
    await c.load();
    await c.choose(DiscoveryReaction.interested);
    expect(c.index, 0);
    expect(c.error, isNotNull);
    expect(c.canChoose, false);
    final op = service.calls.single.operation;
    service.fail = false;
    await c.retry();
    expect(service.calls.last.operation, op);
    expect(c.index, 1);
    expect(c.error, isNull);
  });
  test(
      'account change and disposal discard late response and forbid new writes',
      () async {
    var current = true;
    final service = SwipeMemoryService()..gate = Completer<DiscoveryReceipt>();
    final c = TasteSwipeController(
        userId: 'fixture', isCurrent: () => current, service: service);
    await c.load();
    final save = c.choose(DiscoveryReaction.interested);
    current = false;
    service.gate!.complete(const DiscoveryReceipt(revision: 'late'));
    await save;
    expect(c.answers, isEmpty);
    await c.choose(DiscoveryReaction.notForMe);
    expect(service.calls, hasLength(1));
    c.dispose();
    await c.retry();
    expect(service.calls, hasLength(1));
  });
}
