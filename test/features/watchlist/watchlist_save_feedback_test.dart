import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/storage/account_guidance_store.dart';
import 'package:flixie_app/features/watchlist/presentation/watchlist_save_feedback.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import '../../support/film_guidance_fixture.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AccountGuidanceStore.resetSession();
  });
  Future<(GuidanceAuth, GuidanceSoonService, WatchSoonController)> mount(
      WidgetTester t) async {
    final auth = GuidanceAuth(), service = GuidanceSoonService();
    final soon = WatchSoonController(service: service)
      ..syncUser(auth.dbUser!.id, 0);
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
              body: TextButton(
                  onPressed: () => showWatchlistSaveFeedback(context,
                      owner: 'fictional-casey',
                      movie: guideAlien,
                      isCurrent: () => auth.dbUser?.id == 'fictional-casey'),
                  child: const Text('Saved film result')))),
      GoRoute(
          path: '/watchlist',
          builder: (_, __) => const Scaffold(body: Text('Your saved films')))
    ]);
    addTearDown(() {
      router.dispose();
      soon.dispose();
      auth.dispose();
    });
    await t.pumpWidget(guidanceApp(auth: auth, router: router, soon: soon));
    await t.pumpAndSettle();
    return (auth, service, soon);
  }

  testWidgets(
      'first save teaches once; Done keeps the film and later saves are quiet across restart',
      (t) async {
    final (auth, service, soon) = await mount(t);
    await t.tap(find.text('Saved film result'));
    await t.pumpAndSettle();
    expect(find.text('Alien is in your watchlist'), findsOneWidget);
    expect(service.writes, 0);
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
    expect(auth.dbUser!.movieWatchlist!.single.movieId, 348);
    expect(soon.items, isEmpty);
    AccountGuidanceStore.resetSession();
    await t.tap(find.text('Saved film result'));
    await t.pumpAndSettle();
    expect(find.text('Alien is in your watchlist'), findsNothing);
    expect(find.text('Alien saved to Watchlist'), findsOneWidget);
    await t.tap(find.text('Watchlist'));
    await t.pumpAndSettle();
    expect(find.text('Your saved films'), findsOneWidget);
  });
  testWidgets(
      'Watch soon is explicit, failure retains the save and retry makes one priority',
      (t) async {
    final (auth, service, soon) = await mount(t);
    service.fail = true;
    await t.tap(find.text('Saved film result'));
    await t.pumpAndSettle();
    await t.tap(find.text('Add to Watch soon'));
    await t.pumpAndSettle();
    expect(soon.items, isEmpty);
    expect(auth.dbUser!.movieWatchlist!.single.movieId, 348);
    expect(find.textContaining('Couldn’t save Watch soon'), findsOneWidget);
    service.fail = false;
    await t.tap(find.text('Add to Watch soon'));
    await t.pumpAndSettle();
    expect(soon.contains(348), isTrue);
    expect(service.writes, 2);
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
  testWidgets(
      'changing account removes the private sheet without touching the new account',
      (t) async {
    final (auth, service, _) = await mount(t);
    await t.tap(find.text('Saved film result'));
    await t.pumpAndSettle();
    auth.select(guideUser('fictional-robin'));
    await t.pumpAndSettle();
    expect(find.text('Alien is in your watchlist'), findsNothing);
    expect(service.writes, 0);
  });
  for (final spec in [
    (320.0, 568.0, 2.0),
    (844.0, 390.0, 2.0),
    (834.0, 1194.0, 1.0)
  ]) {
    testWidgets('first-save actions remain scrollable at $spec', (t) async {
      t.view.physicalSize = Size(spec.$1, spec.$2);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final auth = GuidanceAuth();
      final service = GuidanceSoonService();
      final soon = WatchSoonController(service: service)
        ..syncUser(auth.dbUser!.id, 0);
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
                body: TextButton(
                    onPressed: () => showWatchlistSaveFeedback(context,
                        owner: auth.dbUser!.id,
                        movie: guideAlien,
                        isCurrent: () => true),
                    child: const Text('Save'))))
      ]);
      addTearDown(() {
        router.dispose();
        soon.dispose();
        auth.dispose();
      });
      await t.pumpWidget(guidanceApp(
          auth: auth, router: router, soon: soon, textScale: spec.$3));
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Add to Watch soon'));
      await t.tap(find.text('Add to Watch soon'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Done'));
      await t.tap(find.text('Done'));
      await t.pumpAndSettle();
      expect(soon.contains(348), true);
      expect(t.takeException(), isNull);
    });
  }
}
