// Debug-only, fictional account/transport verification on a dedicated device.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:patrol/patrol.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:flixie_app/features/watch_plans/models/unified_watch_plan.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/home_watch_plans_carousel.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/unified_plan_composer.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/shared/watch_plan_components.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watch_request.dart';
import '../test/features/watch_plans/watch_plan_preview_test.dart'
    show PreviewCache;
import '../test/support/unified_plan_fixture.dart';
import '../test/support/watchlist_auth.dart';

const alien = MovieShort(
    id: 348, name: 'Alien', poster: '/vfrQk5IPloGg1v9Rzbh2Eg3VGyM.jpg');
const obsession = MovieShort(
    id: 1339713, name: 'Obsession', poster: '/bRwnj8WEKBCvmfeUNOukJPwB43K.jpg');

class _Service extends UnifiedPlanFixtureService {
  @override
  Future<List<MovieShort>> searchMovies(String query) async => [obsession];
}

class _Cache extends PreviewCache {
  _Cache() {
    for (var i = 0; i < 4; i++) {
      final json = unifiedPlanJson(timed: true)..['id'] = 'preview-$i';
      (json['films'] as List)[0]['posterPath'] = alien.poster;
      if (i == 0) {
        json['ownerId'] = 'jamie';
        (json['people'] as List)[0]['response'] = 'pending';
      }
      examples.add(UnifiedWatchPlan.fromJson(json));
    }
  }
  final examples = <UnifiedWatchPlan>[];
  @override
  List<UnifiedWatchPlan> get unified => examples;
}

void main() => patrolTest(
        'Browse three Home plans with total count, mini poster stack and solo place choices',
        ($) async {
      // Patrol executes this fixture as a native test outside the test/ folder.
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      final cache = _Cache(), service = _Service(), auth = TestAuth();
      addTearDown(cache.dispose);
      addTearDown(auth.dispose);
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
                appBar: AppBar(title: const FlixieWordmark(), actions: [
                  TextButton(
                      onPressed: () => context.push('/compose'),
                      child: const Text('Make a plan'))
                ]),
                body: const SingleChildScrollView(
                    child: HomeWatchPlansCarousel()))),
        GoRoute(
            path: '/compose',
            builder: (_, __) => Scaffold(
                body: SafeArea(
                    child: UnifiedPlanComposer(
                        viewer: const WatchRequestUser(
                            id: 'viewer',
                            username: 'Maya',
                            profileBadges: ['OG_USER']),
                        initialMovie: alien,
                        service: service,
                        onSaved: (_) {})))),
        GoRoute(
            path: '/plans',
            builder: (_, __) => const Scaffold(body: Text('All plans opened'))),
        GoRoute(
            path: '/plans/:id',
            builder: (_, s) =>
                Scaffold(body: Text('Opened ${s.pathParameters['id']}'))),
      ]);
      addTearDown(router.dispose);
      await $.pumpWidgetAndSettle(MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<WatchRequestCache>.value(value: cache)
          ],
          child: MaterialApp.router(
              theme: AppTheme.darkTheme, routerConfig: router)));
      await $(find.text('See all (4)')).waitUntilVisible();
      for (var i = 0; i < 3; i++) {
        expect(find.byKey(ValueKey('home-watch-plan-unified:preview-$i')),
            findsOneWidget);
      }
      expect(find.byKey(const ValueKey('home-watch-plan-unified:preview-3')),
          findsNothing);
      debugPrint('WATCH_PLAN_UI_HOME_READY');
      await Future<void>.delayed(const Duration(seconds: 8));
      await $(find.text('See all (4)')).tap();
      expect(find.text('All plans opened'), findsOneWidget);
      router.pop();
      await $.pumpAndSettle();
      await $(find.text('Make a plan')).tap();
      expect(
          $.tester
              .widget<WatchPlanPosterStack>(find.byType(WatchPlanPosterStack))
              .posters,
          hasLength(1));
      await $.tester.ensureVisible(find.text('Add film option'));
      await $(find.text('Add film option')).tap();
      await $(find.byType(TextField).last).enterText('Obsession');
      FocusManager.instance.primaryFocus?.unfocus();
      await $.pumpAndSettle();
      await $(find.text('Obsession').last).tap();
      expect(
          $.tester
              .widget<WatchPlanPosterStack>(find.byType(WatchPlanPosterStack))
              .posters,
          hasLength(2));
      debugPrint('WATCH_PLAN_UI_POSTERS_READY');
      await Future<void>.delayed(const Duration(seconds: 8));
      await $.tester.ensureVisible(find.text('Place to decide'));
      await $(find.text('Place to decide')).tap();
      expect(find.text('At home'), findsOneWidget);
      expect(find.text('Together at home'), findsNothing);
      expect(find.text('Watching separately'), findsNothing);
      await $(find.text('At home')).tap();
      expect(find.text('Who’s hosting?'), findsNothing);
      debugPrint('WATCH_PLAN_UI_SOLO_READY');
      await Future<void>.delayed(const Duration(seconds: 8));
      await $(find.text('Done')).tap();
      expect(find.text('At your home'), findsOneWidget);
    });
