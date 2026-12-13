import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/watch_plans/models/unified_watch_plan.dart';
import 'package:flixie_app/features/watch_plans/presentation/pages/unified_watch_plans_page.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/watch_plan_list_card.dart';
import '../../support/unified_plan_fixture.dart';
import '../../support/watchlist_auth.dart';
import 'watch_plan_preview_test.dart' show PreviewCache;
import 'support/shared_viewing_fixture.dart';

class _ListService extends UnifiedPlanFixtureService {
  _ListService({this.withUnified = false})
      : super(
            initial: unifiedPlanJson()
              ..['firstWatch'] = {
                'userId': 'viewer',
                'watchedAt': '2026-11-12T12:00:00Z'
              });
  final bool withUnified;
  @override
  Future<List<UnifiedWatchPlan>> plans() async => withUnified ? [value] : [];
}

Future<GoRouter> _open(WidgetTester t, PreviewCache cache,
    {bool light = false,
    double scale = 1,
    bool unified = false,
    bool past = false}) async {
  SharedPreferences.setMockInitialValues({});
  final auth = TestAuth();
  addTearDown(auth.dispose);
  addTearDown(cache.dispose);
  final router = GoRouter(routes: [
    GoRoute(
        path: '/',
        builder: (_, __) =>
            UnifiedWatchPlansPage(service: _ListService(withUnified: unified))),
    GoRoute(
        path: '/watch-requests/:id',
        builder: (_, s) =>
            Scaffold(body: Text('Opened ${s.pathParameters['id']}'))),
  ]);
  addTearDown(router.dispose);
  await t.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<WatchRequestCache>.value(value: cache),
      ],
      child: MaterialApp.router(
        theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!),
      )));
  await t.pumpAndSettle();
  if (past) {
    await t.tap(find.text('Past'));
    await t.pumpAndSettle();
  }
  return router;
}

void main() {
  for (final size in [const Size(320, 740), const Size(834, 1194)]) {
    for (final scale in [1.0, 2.0]) {
      for (final light in [false, true]) {
        testWidgets(
            'logged shared viewing shows everyone and actual date at $size / $scale / light $light',
            (t) async {
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          final cache = PreviewCache()..directPlans = [sharedViewingFixture()];
          await _open(t, cache, scale: scale, light: light, past: true);
          final card = find.byType(WatchPlanListCard);
          await t.ensureVisible(card);
          expect(find.text('Jamie, Robin'), findsOneWidget);
          expect(find.textContaining('Watched on'), findsOneWidget);
          expect(find.text('Date to decide'), findsNothing);
          final avatars = t.widgetList<ProfileAvatarView>(find.descendant(
              of: card, matching: find.byType(ProfileAvatarView)));
          expect(
              avatars.map((a) => a.profileBadges),
              containsAll([
                ['OG_USER'],
                ['EARLY_ADOPTER'],
                ['FOUNDER']
              ]));
          expect(t.getSize(card).height, greaterThanOrEqualTo(44));
          await t.ensureVisible(find.text('Alien'));
          await t.tap(find.text('Alien'));
          await t.pumpAndSettle();
          expect(find.text('Opened shared-alien'), findsOneWidget);
          expect(t.takeException(), isNull);
        });
      }
    }
  }
  testWidgets('date unsure never falls back to a planned or submission date',
      (t) async {
    final cache = PreviewCache()
      ..directPlans = [
        sharedViewingFixture(knownDate: false, scheduledFor: DateTime(2099))
      ];
    await _open(t, cache, past: true);
    expect(find.text('Watched · date unsure'), findsOneWidget);
    expect(find.text('Date to decide'), findsNothing);
    expect(find.textContaining('2099'), findsNothing);
  });
  testWidgets('returning from a plan refreshes the logged summary', (t) async {
    final cache = PreviewCache()
      ..directPlans = [sharedViewingFixture(logged: false)];
    final router = await _open(t, cache);
    expect(find.text('Date to decide'), findsOneWidget);
    await t.tap(find.byType(WatchPlanListCard));
    await t.pumpAndSettle();
    cache.directPlans = [sharedViewingFixture()];
    router.pop();
    await t.pumpAndSettle();
    expect(find.byType(WatchPlanListCard), findsNothing);
    await t.tap(find.text('Past'));
    await t.pumpAndSettle();
    expect(find.textContaining('Watched on'), findsOneWidget);
    expect(find.text('Date to decide'), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets('unified shared recaps use the same actual-date rule in the hub',
      (t) async {
    await _open(t, PreviewCache(), unified: true);
    expect(find.textContaining('Watched on'), findsOneWidget);
    expect(find.text('Date to decide'), findsNothing);
    expect(find.byType(WatchPlanListCard), findsOneWidget);
  });
}
