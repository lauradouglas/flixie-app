import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/taste/presentation/pages/taste_swipe_page.dart';
import '../../authentication/signup_journey_test.dart' show JourneyAuth;
import 'taste_swipe_fixture.dart';

Future<void> tasteWatchedJourney(WidgetTester tester,
    {double scale = 1,
    bool light = false,
    Future<void> Function(String stage)? capture}) async {
  final api = SwipeApiFixture(), auth = JourneyAuth();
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
  MovieService().clearCache();
  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  final watched = find.byKey(const ValueKey('already-watched'));
  try {
    await tester.runAsync(cacheSwipeFixturePosters);
    await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
            routerConfig: router,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!))));
    await tester.pumpAndSettle();
    await tap(find.text('Tune your picks'));
    await tester.ensureVisible(watched);
    await tester.pumpAndSettle();
    await capture?.call('01-watched-action');
    await tap(watched);
    expect(find.text('Date unknown'), findsOneWidget);
    expect(find.text('Aftersun', skipOffstage: false), findsWidgets);
    await capture?.call('02-watch-only');
    await tap(find.byTooltip('Close'));
    expect(api.watchInputs, isEmpty, reason: 'cancelling creates no watch');
    expect(find.text('Aftersun'), findsOneWidget);
    expect(auth.refreshes, 0);
    await tap(watched);
    await tap(find.text('Save watch'));
    expect(api.watchReceipts, hasLength(1));
    expect(api.watchInputs.single['rating'], isNull);
    expect(api.watchInputs.single['watchedAt'], isNull);
    expect(api.watchInputs.single['userId'], 'fixture');
    expect(find.text('Arrival'), findsOneWidget);
    expect(auth.refreshes, 1);
    expect(api.choices, isEmpty,
        reason: 'a watch never becomes a private interest vote');
    // A neutral swipe can be undone; a real watch is retained.
    await tap(find.byKey(const ValueKey('not-sure')));
    await tap(find.byKey(const ValueKey('undo-swipe')));
    expect(find.text('Arrival'), findsOneWidget);
    expect(api.watchReceipts, hasLength(1));
    await tap(watched);
    final rating = find.byWidgetPredicate((widget) =>
        widget is Semantics && widget.properties.label == 'Rate 8 out of 10');
    await tap(rating);
    expect(find.text('8 / 10'), findsOneWidget);
    await capture?.call('03-optional-rating');
    api.loseWatchResponse = true;
    await tap(find.text('Save watch'));
    expect(find.text('8 / 10'), findsOneWidget);
    expect(find.text('Save watch'), findsOneWidget);
    expect(api.watchReceipts, hasLength(2));
    final failed = api.watchInputs.last;
    await tap(find.text('Save watch'));
    expect(api.watchInputs.last['draftId'], failed['draftId']);
    expect(api.watchInputs.last['rating'], 8);
    expect(api.watchReceipts, hasLength(2),
        reason: 'lost acknowledgement retry is idempotent');
    expect(find.text('Get Out'), findsOneWidget);
    expect(auth.refreshes, 2);
    await tap(find.text('Finish'));
    expect(find.text('2 watches logged.'), findsOneWidget);
    await capture?.call('04-watches-logged');
    await tap(find.text('See your picks'));
    expect(find.text('For you fixture'), findsOneWidget);
    expect(tester.takeException(), isNull);
  } finally {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    ApiClient.useClientForTesting(null);
    MovieService().clearCache();
    router.dispose();
    auth.dispose();
  }
}
