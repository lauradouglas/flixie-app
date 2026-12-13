import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/social_watch_plans_entry.dart';
import '../../support/watchlist_auth.dart';
import 'watch_plan_preview_test.dart' show PreviewCache, previewPlan;

void main() {
  for (final (size, scale, light) in [
    (const Size(320, 568), 2.0, false),
    (const Size(430, 932), 1.0, false),
    (const Size(844, 390), 2.0, false),
    (const Size(1024, 768), 1.0, true),
  ]) {
    testWidgets(
        'preview and full-hub actions fit $size at $scale text, light=$light',
        (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final auth = TestAuth(),
          cache = PreviewCache()
            ..directPlans = [
              previewPlan(date: DateTime(2099, 11, 7, 20)),
              previewPlan(id: 'reply', title: 'Spider-Man', status: 'PENDING'),
            ];
      addTearDown(auth.dispose);
      addTearDown(cache.dispose);
      final router = GoRouter(initialLocation: '/social', routes: [
        GoRoute(
            path: '/social',
            builder: (_, __) => Scaffold(
                appBar: AppBar(title: const Text('Social')),
                body: const Column(children: [
                  SocialWatchPlansEntry(),
                  Expanded(child: Text('Activity feed'))
                ]))),
        for (final path in ['/plans', '/watch-requests/:id'])
          GoRoute(
              path: path,
              builder: (context, state) => Scaffold(
                  appBar: AppBar(), body: Text('Opened ${state.uri.path}'))),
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
                  child: child!))));
      await t.pumpAndSettle();
      expect(find.text('Alien with Jamie'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.tap(find.text('See all'));
      await t.pumpAndSettle();
      expect(find.text('Opened /plans'), findsOneWidget);
      router.pop();
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Alien with Jamie'));
      await t.tap(find.text('Alien with Jamie'));
      await t.pumpAndSettle();
      expect(find.text('Opened /watch-requests/alien'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
  testWidgets(
      'empty and failed previews keep the full hub reachable and retry recovers',
      (t) async {
    final auth = TestAuth(), cache = PreviewCache()..failGroups = true;
    addTearDown(auth.dispose);
    addTearDown(cache.dispose);
    await t.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<WatchRequestCache>.value(value: cache),
        ],
        child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(body: SocialWatchPlansEntry()))));
    await t.pumpAndSettle();
    expect(find.text('Couldn’t load your plans preview'), findsOneWidget);
    expect(find.text('See all'), findsOneWidget);
    expect(find.text('0 upcoming'), findsNothing);
    cache.failGroups = false;
    await t.tap(find.text('Retry plans preview'));
    await t.pumpAndSettle();
    expect(find.text('Plan a film with your people'), findsOneWidget);
    expect(find.text('See all'), findsOneWidget);
    expect(find.text('Retry plans preview'), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
