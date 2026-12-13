import 'package:flixie_app/features/watch_plans/models/unified_watch_plan.dart';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:flixie_app/features/social/data/group_service.dart';
import 'package:flixie_app/features/watch_plans/models/watch_plan_preview.dart';
import 'package:flixie_app/features/watch_plans/presentation/controllers/watch_plan_preview_controller.dart';
import 'package:flixie_app/models/watch_request.dart';
import 'package:flixie_app/models/group.dart';
import 'package:flixie_app/models/group_watch_request.dart';
import '../../support/unified_plan_fixture.dart';
import 'support/shared_viewing_fixture.dart';

final previewNow = DateTime(2026, 11, 7, 18);
WatchRequest previewPlan(
        {String id = 'alien',
        String title = 'Alien',
        String status = 'ACCEPTED',
        DateTime? date,
        bool dateOnly = false,
        List<String> requesterBadges = const ['EARLY_ADOPTER']}) =>
    WatchRequest(
        id: id,
        requesterId: 'jamie',
        recipientId: 'viewer',
        type: 'MOVIE_WATCH_REQUEST',
        status: status,
        scheduleStatus: date == null ? 'NONE' : 'AGREED',
        scheduledFor: date,
        scheduledDateOnly: dateOnly,
        requester: WatchRequestUser(
            id: 'jamie', username: 'Jamie', profileBadges: requesterBadges),
        recipient: const WatchRequestUser(id: 'viewer', username: 'Casey'),
        movie: WatchRequestMovieDetails(id: 348, title: title));

class PreviewCache extends WatchRequestCache {
  String viewer = 'viewer';
  List<WatchRequest> directPlans = [];
  List<HomeGroupWatchPlan> groupPlans = [];
  List<UnifiedWatchPlan> unifiedPlans = [];
  bool ready = true, failGroups = false;
  int directReads = 0, groupReads = 0;
  Completer<void>? gate;
  @override
  String? get userId => viewer;
  @override
  List<WatchRequest> get direct => directPlans;
  @override
  List<HomeGroupWatchPlan> get home => groupPlans;
  @override
  List<UnifiedWatchPlan> get unified => unifiedPlans;
  @override
  bool get hasDirectSnapshot => ready;
  @override
  bool get hasUnifiedSnapshot => ready;
  @override
  Future<List<UnifiedWatchPlan>> refreshUnified({bool force = true}) async =>
      const [];
  @override
  bool get hasHomeSnapshot => ready && !failGroups;
  @override
  Future<List<WatchRequest>> refreshDirect({bool force = true}) async {
    directReads++;
    await gate?.future;
    return direct;
  }

  @override
  Future<List<HomeGroupWatchPlan>> refreshHome({bool force = true}) async {
    groupReads++;
    await gate?.future;
    if (failGroups) throw StateError('offline');
    return home;
  }
}

void main() {
  for (final rated in [false, true]) {
    test('saving my watch (rated: $rated) hides only my unified preview',
        () async {
      final service = UnifiedPlanFixtureService();
      final cache = PreviewCache()..unifiedPlans = [service.value];
      final c = WatchPlanPreviewController(cache, 'viewer');
      addTearDown(c.dispose);
      addTearDown(cache.dispose);
      expect(c.plans.single.title, 'Alien');

      cache.unifiedPlans = [
        await service.log(service.value, {'rating': rated ? 8 : null})
      ];
      expect(service.value.complete, isFalse);
      expect(c.plans, isEmpty);
      expect(service.value.isPastFor('viewer'), isTrue);

      cache.viewer = 'jamie';
      final other = WatchPlanPreviewController(cache, 'jamie');
      addTearDown(other.dispose);
      expect(other.plans.single.title, 'Alien');
      expect(service.value.isPastFor('jamie'), isFalse);
    });
  }

  test('a personal missed response finishes only that viewer’s unified plan',
      () {
    final json = unifiedPlanJson();
    (json['people'] as List)[0]['missed'] = true;
    final plan = UnifiedWatchPlan.fromJson(json);
    final cache = PreviewCache()..unifiedPlans = [plan];
    final c = WatchPlanPreviewController(cache, 'viewer');
    addTearDown(c.dispose);
    addTearDown(cache.dispose);
    expect(c.plans, isEmpty);
    expect(plan.isPastFor('viewer'), isTrue);
    expect(plan.isPastFor('jamie'), isFalse);
  });

  test('saving a direct response hides my preview and keeps others outstanding',
      () {
    final cache = PreviewCache()
      ..directPlans = [sharedViewingFixture(logged: false)];
    final c = WatchPlanPreviewController(cache, 'viewer');
    final history =
        WatchPlanPreviewController(cache, 'viewer', includeFinished: true);
    addTearDown(c.dispose);
    addTearDown(history.dispose);
    addTearDown(cache.dispose);
    expect(c.plans.single.title, 'Alien');
    cache.directPlans = [sharedViewingFixture()];
    expect(c.plans, isEmpty);
    expect(history.plans.single.finishedForViewer, isTrue);

    cache.viewer = 'jamie';
    final other = WatchPlanPreviewController(cache, 'jamie');
    addTearDown(other.dispose);
    expect(other.plans.single.title, 'Alien');
    expect(other.plans.single.finishedForViewer, isFalse);
  });

  for (final ownState in [
    {'watchEntryId': 'my-watch'},
    {'watchedAt': '2026-11-12T12:00:00Z', 'rating': 8},
    {'missedAt': '2026-11-12T12:00:00Z'},
  ]) {
    test('a group personal completion $ownState hides only my preview', () {
      final plan = GroupWatchRequest.fromJson({
        'id': 'club-alien',
        'userId': 'viewer',
        'status': 'OPEN',
        'movieTitle': 'Alien',
        'memberStatuses': [
          {'memberId': 'viewer', 'status': 'ACCEPTED', ...ownState},
          {'memberId': 'jamie', 'status': 'ACCEPTED'},
        ],
      });
      final cache = PreviewCache()
        ..groupPlans = [
          HomeGroupWatchPlan(
              const Group(id: 'club', name: 'Film club', ownerId: 'viewer'),
              plan)
        ];
      final c = WatchPlanPreviewController(cache, 'viewer');
      addTearDown(c.dispose);
      addTearDown(cache.dispose);
      expect(c.plans, isEmpty);
      cache.viewer = 'jamie';
      final other = WatchPlanPreviewController(cache, 'jamie');
      addTearDown(other.dispose);
      expect(other.plans.single.title, 'Alien');
    });
  }

  test(
      'nearest scheduled film wins; reply counts exclude declined and archived plans',
      () {
    final cache = PreviewCache()
      ..directPlans = [
        previewPlan(
            id: 'later',
            title: 'The Odyssey',
            date: previewNow.add(const Duration(days: 7))),
        previewPlan(date: previewNow.add(const Duration(hours: 2))),
        previewPlan(id: 'reply', title: 'Spider-Man', status: 'PENDING'),
        previewPlan(id: 'declined', status: 'DECLINED'),
        previewPlan(id: 'done', status: 'COMPLETED'),
      ];
    final c =
        WatchPlanPreviewController(cache, 'viewer', now: () => previewNow);
    addTearDown(c.dispose);
    addTearDown(cache.dispose);
    expect(c.plans.first.title, 'Alien');
    expect(c.plans.where((p) => p.needsReply).length, 1);
    expect(c.plans.map((p) => p.id), isNot(contains('direct:declined')));
    expect(c.plans.map((p) => p.id), isNot(contains('direct:done')));
    expect(c.plans.first.route, '/watch-requests/alien');
  });
  test('date-only plans retain their calendar day and remain upcoming all day',
      () {
    final p = directPlanPreview(
        previewPlan(date: DateTime.utc(2026, 11, 7, 12), dateOnly: true),
        'viewer',
        previewNow)!;
    expect(p.upcoming(previewNow), isTrue);
    expect(p.upcoming(DateTime(2026, 11, 8)), isFalse);
  });
  test(
      'accepted group member is not asked to reply again and canonical link is retained',
      () {
    GroupWatchRequest group(String response) => GroupWatchRequest.fromJson({
          'id': 'mirror',
          'pgGroupRequestId': 'canonical',
          'userId': 'robin',
          'status': 'OPEN',
          'movieTitle': 'Obsession',
          'memberStatuses': [
            {'memberId': 'viewer', 'status': response},
          ],
        });
    final accepted = groupPlanPreview(
        group('ACCEPTED'), 'film-club', 'Film club', 'viewer', previewNow)!;
    expect(accepted.needsReply, isFalse);
    expect(Uri.parse(accepted.route).queryParameters['requestId'], 'canonical');
    expect(
        groupPlanPreview(group('PENDING'), 'film-club', 'Film club', 'viewer',
                previewNow)!
            .needsReply,
        isTrue);
    expect(
        groupPlanPreview(
            group('DECLINED'), 'film-club', 'Film club', 'viewer', previewNow),
        isNull);
  });
  test(
      'source failure preserves known preview without claiming complete counts; retry recovers',
      () async {
    final cache = PreviewCache()
      ..directPlans = [previewPlan()]
      ..failGroups = true;
    final c = WatchPlanPreviewController(cache, 'viewer');
    addTearDown(c.dispose);
    addTearDown(cache.dispose);
    await c.load();
    expect(c.plans.single.title, 'Alien');
    expect(c.failed, isTrue);
    expect(c.complete, isFalse);
    cache.failGroups = false;
    await c.load(force: true);
    expect(c.complete, isTrue);
    expect(c.failed, isFalse);
  });
  test(
      'account replacement hides the preview synchronously and rejects late completion',
      () async {
    final cache = PreviewCache()
      ..directPlans = [previewPlan()]
      ..gate = Completer<void>();
    final c = WatchPlanPreviewController(cache, 'viewer');
    addTearDown(c.dispose);
    addTearDown(cache.dispose);
    final pending = c.load();
    cache.viewer = 'another-account';
    expect(c.plans, isEmpty);
    cache.gate!.complete();
    await pending;
    expect(c.plans, isEmpty);
    expect(c.complete, isFalse);
  });
  test(
      'direct and group plans share one ordered projection and overlapping reads coalesce',
      () async {
    final cache = PreviewCache()
      ..directPlans = [previewPlan()]
      ..groupPlans = [
        HomeGroupWatchPlan(
            const Group(id: 'club', name: 'Film club', ownerId: 'robin'),
            GroupWatchRequest.fromJson({
              'id': 'group',
              'userId': 'viewer',
              'status': 'OPEN',
              'movieTitle': 'The Odyssey'
            }))
      ]
      ..gate = Completer<void>();
    final c = WatchPlanPreviewController(cache, 'viewer');
    addTearDown(c.dispose);
    addTearDown(cache.dispose);
    final a = c.load(), b = c.load();
    expect(identical(a, b), isTrue);
    cache.gate!.complete();
    await a;
    expect(c.plans.map((p) => p.title), containsAll(['Alien', 'The Odyssey']));
    expect(cache.directReads, 1);
    expect(cache.groupReads, 1);
  });
}
