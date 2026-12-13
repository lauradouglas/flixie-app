import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:flixie_app/features/watch_plans/models/unified_watch_plan.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/home_watch_plans_carousel.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import '../../support/unified_plan_fixture.dart';
import '../../support/watchlist_auth.dart';
import 'watch_plan_preview_test.dart' show PreviewCache, previewPlan;

class _Cache extends PreviewCache {
  final own = <UnifiedWatchPlan>[];
  @override
  List<UnifiedWatchPlan> get unified => own;
}

void main() {
  for (final (size, scale) in [
    (const Size(320, 568), 2.0),
    (const Size(430, 932), 1.0),
    (const Size(844, 390), 1.5),
    (const Size(1024, 768), 1.0)
  ]) {
    testWidgets(
        'Home shows three complete rows, the total and correct routes at $size / $scale',
        (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final auth = TestAuth();
      final cache = _Cache();
      cache.directPlans = [
        previewPlan(id: 'reply', title: 'Spider-Man', status: 'PENDING'),
        previewPlan(
            id: 'alien',
            title: 'Alien',
            date: DateTime(2099),
            requesterBadges: const ['BORDER_CHRISTMAS_LIGHTS']),
        previewPlan(id: 'later', title: 'Obsession', date: DateTime(2099, 12))
      ];
      cache.own.add(
          UnifiedWatchPlan.fromJson(unifiedPlanJson()..['id'] = 'new-plan'));
      addTearDown(auth.dispose);
      addTearDown(cache.dispose);
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (_, __) => const Scaffold(
                body: SingleChildScrollView(child: HomeWatchPlansCarousel()))),
        for (final path in ['/plans', '/plans/:id', '/watch-requests/:id'])
          GoRoute(
              path: path,
              builder: (_, s) => Scaffold(body: Text('Opened ${s.uri.path}'))),
      ]);
      addTearDown(router.dispose);
      await t.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<WatchRequestCache>.value(value: cache)
          ],
          child: MaterialApp.router(
              theme: AppTheme.darkTheme,
              routerConfig: router,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!))));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull,
          reason: 'Plan cards must lay out with each person’s selected border');
      expect(find.text('See all (4)'), findsOneWidget);
      expect(find.byKey(const ValueKey('home-watch-plan-direct:reply')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('home-watch-plan-direct:alien')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('home-watch-plan-direct:later')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('home-watch-plan-unified:new-plan')),
          findsNothing);
      final cards = t
          .widgetList<Material>(find.byWidgetPredicate((w) =>
              w is Material && w.key.toString().contains('home-watch-plan-')))
          .map((w) => w.key)
          .toList();
      expect(cards.first, const ValueKey('home-watch-plan-direct:reply'));
      expect(
          t
              .widgetList<ProfileAvatarView>(find.byType(ProfileAvatarView))
              .any((a) => a.profileBadges.contains('EARLY_ADOPTER')),
          true);
      expect(
          t
              .widgetList<ProfileAvatarView>(find.byType(ProfileAvatarView))
              .any((a) => a.profileBadges.contains('BORDER_CHRISTMAS_LIGHTS')),
          true);
      final first = find.byKey(const ValueKey('home-watch-plan-direct:reply'));
      final second = find.byKey(const ValueKey('home-watch-plan-direct:alien'));
      final third = find.byKey(const ValueKey('home-watch-plan-direct:later'));
      expect(t.getRect(second).top, greaterThan(t.getRect(first).bottom));
      expect(t.getRect(third).top, greaterThan(t.getRect(second).bottom));
      expect(t.getRect(first).width, closeTo(size.width - 32, 1));
      await t.ensureVisible(
          find.byKey(const ValueKey('home-watch-plan-direct:later')));
      await t.tap(find.byKey(const ValueKey('home-watch-plan-direct:later')));
      await t.pumpAndSettle();
      expect(find.text('Opened /watch-requests/later'), findsOneWidget);
      router.pop();
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('See all (4)'));
      await t.tap(find.text('See all (4)'));
      await t.pumpAndSettle();
      expect(find.text('Opened /plans'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
