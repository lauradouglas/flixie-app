import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:flixie_app/features/watch_plans/models/unified_watch_plan.dart';
import 'package:flixie_app/features/watch_plans/presentation/pages/unified_watch_plans_page.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/home_watch_plans_carousel.dart';
import '../../support/api_fixture.dart';
import '../../support/unified_plan_fixture.dart';
import '../../support/watchlist_auth.dart';
import 'watch_plan_preview_test.dart' show PreviewCache, previewPlan;

class _PlanCache extends PreviewCache {
  _PlanCache(this.service);
  final UnifiedPlanFixtureService service;
  @override
  List<UnifiedWatchPlan> get unified => [service.value];
  @override
  Future<List<UnifiedWatchPlan>> refreshUnified({bool force = true}) async =>
      unified;
}

void main() {
  testWidgets(
      'saving my rating removes the Home prompt and keeps my plan in Past',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    useApiFixture(MockClient((r) async {
      if (r.method == 'GET' && r.url.path == '/movies/id/348') {
        return http.Response(
            jsonEncode({
              'id': 348,
              'title': 'Alien',
              'releaseDate': '1979-05-25',
              'status': 'Released',
            }),
            200);
      }
      throw StateError('Unexpected fixture request: ${r.method} ${r.url.path}');
    }));
    final service = UnifiedPlanFixtureService();
    final cache = _PlanCache(service)
      ..directPlans = [previewPlan(id: 'obsession', title: 'Obsession')];
    final auth = TestAuth();
    addTearDown(cache.dispose);
    addTearDown(auth.dispose);
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(
              body: SingleChildScrollView(child: HomeWatchPlansCarousel()))),
      GoRoute(
          path: '/plans',
          builder: (_, __) => UnifiedWatchPlansPage(service: service)),
      GoRoute(
          path: '/plans/:id',
          builder: (_, s) => UnifiedWatchPlansPage(
              id: s.pathParameters['id'], service: service)),
    ]);
    addTearDown(router.dispose);
    await t.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<WatchRequestCache>.value(value: cache),
        ],
        child: MaterialApp.router(
            theme: AppTheme.darkTheme, routerConfig: router)));
    await t.pumpAndSettle();
    expect(find.text('See all (2)'), findsOneWidget);
    await t.tap(
        find.byKey(const ValueKey('home-watch-plan-unified:example-plan')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Log my watch'));
    await t.tap(find.text('Log my watch'));
    await t.pumpAndSettle();
    final rating = find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == 'Rate 8 out of 10');
    await t.ensureVisible(rating);
    await t.tap(rating);
    await t.pump();
    await t.tap(find.text('Save watch'));
    await t.pumpAndSettle();
    expect(service.logs.single['rating'], 8);
    expect(service.value.person('jamie')!.logged, isFalse);
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();

    router.pop();
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-watch-plan-unified:example-plan')),
        findsNothing);
    expect(find.text('See all (1)'), findsOneWidget);
    expect(find.text('Obsession'), findsOneWidget);
    await t.tap(find.text('See all (1)'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('watch-plan-example-plan')), findsNothing);
    await t.tap(find.text('Past'));
    await t.pumpAndSettle();
    expect(
        find.byKey(const ValueKey('watch-plan-example-plan')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('watch-plan-example-plan')));
    await t.pumpAndSettle();
    expect(find.text('Your watch is logged'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
