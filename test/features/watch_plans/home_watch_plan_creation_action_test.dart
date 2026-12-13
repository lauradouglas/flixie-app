import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/home_watch_plans_carousel.dart';
import '../../support/watchlist_auth.dart';
import 'watch_plan_preview_test.dart' show PreviewCache, previewPlan;

void main() {
  testWidgets('failed plan reads keep creation, full plans and retry reachable',
      (t) async {
    final auth = TestAuth();
    final cache = PreviewCache()..failGroups = true;
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (_, __) => Scaffold(
              body: SingleChildScrollView(
                  child: HomeWatchPlansCarousel(onCreate: () {})))),
      GoRoute(
          path: '/plans',
          builder: (_, __) => const Scaffold(body: Text('All plans'))),
    ]);
    addTearDown(router.dispose);
    addTearDown(auth.dispose);
    addTearDown(cache.dispose);
    await t.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
      ChangeNotifierProvider<WatchRequestCache>.value(value: cache)
    ], child: MaterialApp.router(routerConfig: router)));
    await t.pumpAndSettle();
    expect(find.text('New plan'), findsOneWidget);
    expect(find.text('Couldn’t refresh all plans.'), findsOneWidget);
    expect(find.text('Choose a film to watch with friends.'), findsNothing);
    await t.tap(find.text('See all'));
    await t.pumpAndSettle();
    expect(find.text('All plans'), findsOneWidget);
    router.pop();
    await t.pumpAndSettle();
    cache.failGroups = false;
    await t.tap(find.text('Retry'));
    await t.pumpAndSettle();
    expect(find.text('Couldn’t refresh all plans.'), findsNothing);
    expect(find.text('Choose a film to watch with friends.'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
  for (final size in [const Size(320, 568), const Size(834, 1194)]) {
    for (final scale in [1.0, 2.0]) {
      for (final hasPlan in [false, true]) {
        testWidgets('creation belongs to plans $size/$scale/$hasPlan',
            (t) async {
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          final auth = TestAuth();
          final cache = PreviewCache();
          if (hasPlan) cache.directPlans = [previewPlan()];
          var creates = 0;
          final router = GoRouter(routes: [
            GoRoute(
                path: '/',
                builder: (_, __) => Scaffold(
                    body: SingleChildScrollView(
                        child: HomeWatchPlansCarousel(
                            onCreate: () => creates++)))),
            GoRoute(
                path: '/plans',
                builder: (_, __) => const Scaffold(body: Text('All plans'))),
          ]);
          addTearDown(router.dispose);
          addTearDown(auth.dispose);
          addTearDown(cache.dispose);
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
          expect(find.text('Watch plans'), findsOneWidget);
          expect(find.text('Make a Watch Plan'), findsNothing);
          final create = find.widgetWithText(TextButton, 'New plan');
          await t.ensureVisible(create);
          await t.pumpAndSettle();
          expect(t.getSize(create).height, greaterThanOrEqualTo(44));
          await t.tap(create);
          expect(creates, 1);
          if (hasPlan) {
            expect(find.text('Alien'), findsOneWidget);
            final all = find.text('See all (1)');
            await t.ensureVisible(all);
            await t.pumpAndSettle();
            await t.tap(all);
            await t.pumpAndSettle();
            expect(find.text('All plans'), findsOneWidget);
            router.pop();
            await t.pumpAndSettle();
          } else {
            expect(find.text('Choose a film to watch with friends.'),
                findsOneWidget);
            expect(find.text('See all (0)'), findsNothing);
          }
          // Changing the cache owner cannot expose the old person's content.
          cache.viewer = 'another-account';
          cache.notifyListeners();
          await t.pumpAndSettle();
          expect(find.text('Alien'), findsNothing);
          expect(find.text('New plan'), findsNothing);
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        });
      }
    }
  }
}
