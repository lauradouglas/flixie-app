import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/navigation/tab_refresh_controller.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:flixie_app/features/watch_plans/data/unified_plan_reminders.dart';
import 'package:flixie_app/features/watch_plans/data/unified_watch_plan_service.dart';
import 'package:flixie_app/features/watch_plans/models/unified_watch_plan.dart';
import 'package:flixie_app/features/watch_plans/presentation/controllers/unified_watch_plan_controller.dart';
import 'package:flixie_app/features/watch_plans/presentation/pages/unified_watch_plans_page.dart';
import '../../support/unified_plan_fixture.dart';
import 'unified_watch_plans_test.dart' show open;

void transport(Future<http.Response> Function(http.Request) handler) {
  final client = MockClient(handler);
  ApiClient.useClientForTesting(client);
  addTearDown(() {
    ApiClient.useClientForTesting(null);
    client.close();
  });
}

Map<String, dynamic> card(String id, {bool past = false}) =>
    unifiedPlanJson(timed: true)
      ..remove('votes')
      ..['id'] = id
      ..['status'] = past ? 'cancelled' : 'active';

void main() {
  testWidgets(
      'Watch Plans uses one active read per refresh and pages only after Past is tapped',
      (t) async {
    final requests = <String>[];
    transport((request) async {
      if (request.url.path == '/groups/home/watch-plans') {
        return http.Response('{"groups":[]}', 200);
      }
      if (request.url.path != '/watch-plans') return http.Response('[]', 200);
      requests.add(request.url.query);
      final query = request.url.queryParameters;
      final history = query['scope'] == 'history';
      final more = query.containsKey('cursor');
      return http.Response(
          jsonEncode({
            'scope': query['scope'],
            'plans': [
              card(history ? (more ? 'second' : 'first') : 'active',
                  past: history)
            ],
            'nextCursor': history && !more ? 'older' : null,
          }),
          200);
    });
    final cache = WatchRequestCache()..syncUser('viewer', deferWarm: true);
    addTearDown(cache.dispose);
    await open(
        t,
        ChangeNotifierProvider.value(
            value: cache, child: const UnifiedWatchPlansPage()));
    expect(requests, ['scope=active']);
    expect(find.byKey(const ValueKey('watch-plan-active')), findsOneWidget);
    TabRefreshController.watchPlans.value++;
    TabRefreshController.requestSocialRefresh();
    await t.pumpAndSettle();
    expect(requests, ['scope=active', 'scope=active']);
    await t.tap(find.text('Past'));
    await t.pumpAndSettle();
    expect(requests.last, 'scope=history');
    await t.ensureVisible(find.text('Load more plans'));
    await t.tap(find.text('Load more plans'));
    await t.pumpAndSettle();
    expect(requests.last, 'scope=history&cursor=older');
    expect(find.byKey(const ValueKey('watch-plan-first')), findsOneWidget);
    expect(find.byKey(const ValueKey('watch-plan-second')), findsOneWidget);
    expect(find.text('Load more plans'), findsNothing);
    await t.tap(find.text('Active'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('watch-plan-active')), findsOneWidget);
    expect(requests, hasLength(4));
  });

  test(
      'old server pages still combine, and repeated cursors stop instead of looping',
      () async {
    var repeat = false;
    transport((request) async {
      final second = request.url.queryParameters.containsKey('cursor');
      return http.Response(
          jsonEncode({
            'plans': [card(second ? 'two' : 'one')],
            'nextCursor': second && !repeat ? null : 'more'
          }),
          200);
    });
    const service = UnifiedWatchPlanService();
    expect((await service.plans()).map((p) => p.id), ['one', 'two']);
    repeat = true;
    await expectLater(service.plans(), throwsStateError);
  });

  test('a delayed Past response cannot replace Active or survive disposal',
      () async {
    final wait = Completer<http.Response>();
    transport(
        (request) async => request.url.queryParameters['scope'] == 'history'
            ? await wait.future
            : http.Response(
                jsonEncode({
                  'plans': [card('active')]
                }),
                200));
    final c = UnifiedWatchPlanController(
        viewer: 'viewer', service: const UnifiedWatchPlanService());
    final delayed = c.showPast(true);
    await c.showPast(false);
    wait.complete(http.Response(
        jsonEncode({
          'plans': [card('old', past: true)]
        }),
        200));
    await delayed;
    expect(c.plans.single.id, 'active');
    c.dispose();
    expect(c.plans, isEmpty);
  });

  test(
      'only obsolete reminders are cancelled, including changes on another device',
      () async {
    final ids = <String>[];
    var current = true;
    Future<void> reconcile() => reconcileUnifiedReminders([
          UnifiedWatchPlan.fromJson({...card('today'), 'votes': {}}),
          UnifiedWatchPlan.fromJson(
              {...card('declined', past: true), 'votes': {}}),
        ], 'viewer', () => current,
            pending: (_) async => {'today', 'declined', 'no-longer-visible'},
            schedule: (p, _) async {
              ids.add('schedule:${p.id}');
            },
            cancel: (id, {scope = 'DIRECT'}) async {
              ids.add('$scope:$id');
            });
    await reconcile();
    expect(ids,
        ['UNIFIED:declined', 'UNIFIED:no-longer-visible', 'schedule:today']);
    current = false;
    await reconcile();
    expect(ids, hasLength(3));
  });
}
