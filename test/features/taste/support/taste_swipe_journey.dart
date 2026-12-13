import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/taste/presentation/pages/taste_swipe_page.dart';
import 'package:flixie_app/features/taste/models/taste_interest_changes.dart';
import '../../authentication/signup_journey_test.dart' show JourneyAuth;
import 'taste_swipe_fixture.dart';

Future<void> tasteSwipeJourney(WidgetTester tester,
    {double scale = 1,
    bool light = false,
    bool reduceMotion = false,
    bool systemBack = false,
    Future<void> Function(String stage)? capture}) async {
  final api = SwipeApiFixture(), auth = JourneyAuth();
  final beforeRevision = TasteInterestChanges.instance.revision;
  final router = GoRouter(initialLocation: '/profile', routes: [
    GoRoute(
        path: '/',
        builder: (_, __) => const Scaffold(body: Text('For you fixture'))),
    GoRoute(
        path: '/profile',
        builder: (context, _) => Scaffold(
            body: TextButton(
                onPressed: () => context.push('/tune-your-picks'),
                child: const Text('Tune your picks')))),
    GoRoute(
        path: '/tune-your-picks', builder: (_, __) => const TasteSwipePage()),
  ]);
  ApiClient.useClientForTesting(api.client);
  try {
    await tester.runAsync(cacheSwipeFixturePosters);
    await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
            routerConfig: router,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(scale),
                    disableAnimations: reduceMotion),
                child: child!))));
    await tester.pumpAndSettle();
    expect(api.requests, isEmpty,
        reason: 'the entry point does not preload a film pool');
    await tester.tap(find.text('Tune your picks'));
    await tester.pumpAndSettle();
    expect(find.text('Aftersun'), findsOneWidget);
    await capture?.call('01-ready');
    final poster = find.byKey(const ValueKey('swipe-film'));
    await tester.ensureVisible(poster);
    await tester.pumpAndSettle();
    await tester.drag(poster, const Offset(30, 0));
    await tester.pumpAndSettle();
    expect(api.writes, 0, reason: 'short drags cancel');
    final gesture = await tester.startGesture(tester.getCenter(poster));
    await gesture.moveBy(const Offset(20, 0));
    await gesture.moveBy(const Offset(95, 0));
    await tester.pump();
    expect(find.text('Interested'), findsNWidgets(2));
    expect(
        tester
            .getSize(find.byKey(const ValueKey('discovery-reaction-stamp')))
            .height,
        lessThan(tester.getSize(poster).height * .25),
        reason:
            'a reaction stays a compact stamp over the poster at enlarged text');
    await capture?.call('02-drag-right');
    await gesture.up();
    await tester.pumpAndSettle();
    expect(api.choices[965150], 'INTERESTED');
    expect(find.text('Arrival'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('undo-swipe')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('undo-swipe')));
    await tester.pumpAndSettle();
    expect(api.choices[965150], null);
    expect(find.text('Aftersun'), findsOneWidget);
    final writes = api.writes;
    await tester.ensureVisible(find.byKey(const ValueKey('not-sure')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('not-sure')));
    await tester.pumpAndSettle();
    expect(api.writes, writes, reason: 'Skip is neutral and local');
    expect(find.text('Arrival'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('swipe-film')));
    await tester.pumpAndSettle();
    await tester.drag(
        find.byKey(const ValueKey('swipe-film')), const Offset(-160, 0));
    await tester.pumpAndSettle();
    expect(api.choices[329865], 'NOT_FOR_ME');
    expect(find.text('Get Out'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('film-info')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('film-info')));
    await tester.pumpAndSettle();
    expect(find.text('About this film'), findsOneWidget);
    await capture?.call('03-details');
    await tester.tap(find.byTooltip('Close film details'));
    await tester.pumpAndSettle();
    api.loseNextResponse = true;
    await tester.ensureVisible(find.byKey(const ValueKey('interested')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('interested')));
    await tester.pumpAndSettle();
    expect(find.text('Retry reaction'), findsOneWidget);
    expect(find.text('Get Out'), findsOneWidget);
    final lastOperation = api.requests.last.body;
    await tester.ensureVisible(find.text('Retry reaction'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry reaction'));
    await tester.pumpAndSettle();
    expect(api.requests.last.body, lastOperation);
    expect(find.text('Memento'), findsOneWidget);
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    expect(find.text('A little more you.'), findsOneWidget);
    await capture?.call('04-complete');
    if (systemBack) {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Tune your picks'), findsOneWidget);
      expect(find.text('For you fixture'), findsNothing);
    } else {
      await tester.ensureVisible(find.text('See your picks'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('See your picks'));
      await tester.pumpAndSettle();
      expect(find.text('For you fixture'), findsOneWidget);
    }
    expect(TasteInterestChanges.instance.revision, beforeRevision + 1,
        reason: 'one recommendation refresh at session exit');
    expect(auth.refreshes, 0,
        reason: 'swipes do not refresh watched/profile libraries');
    expect(
        api.requests
            .every((r) => r.url.path.startsWith('/users/fixture/taste-swipes')),
        true);
    expect(tester.takeException(), isNull);
  } finally {
    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
    auth.dispose();
    ApiClient.useClientForTesting(null);
    api.client.close();
  }
}
