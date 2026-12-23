import 'dart:async';
import 'dart:convert';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/watch_plans/presentation/pages/unified_watch_plans_page.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/shared/plan_movie_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/api_fixture.dart';
import '../../support/unified_plan_fixture.dart';
import '../../support/watchlist_auth.dart';

Future<GoRouter> openPlan(WidgetTester t, UnifiedPlanFixtureService service,
    {double scale = 1}) async {
  SharedPreferences.setMockInitialValues({});
  final auth = TestAuth();
  addTearDown(auth.dispose);
  final router = GoRouter(routes: [
    GoRoute(
        path: '/',
        builder: (_, __) =>
            UnifiedWatchPlansPage(id: 'example-plan', service: service)),
    GoRoute(
        path: '/movies/:id',
        builder: (_, state) => Scaffold(body: Text(state.uri.toString()))),
  ]);
  addTearDown(router.dispose);
  await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
      value: auth,
      child: MaterialApp.router(
          theme: AppTheme.darkTheme,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!))));
  await t.pumpAndSettle();
  return router;
}

void main() {
  for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
    testWidgets(
        'Trailer uses a red button and white controls in ${theme.brightness}',
        (t) async {
      useApiFixture(MockClient(
          (_) async => http.Response('[{"key":"abcdefghijk"}]', 200)));
      await t.pumpWidget(MaterialApp(
          theme: theme,
          home: const Scaffold(
              body: PlanTrailerButton(movieId: 348, title: 'Alien'))));
      await t.pumpAndSettle();
      final material = find.descendant(
          of: find.byType(PlanTrailerButton), matching: find.byType(Material));
      final color = t.widget<Material>(material.first).color!;
      expect(color, const Color(0xFFD71920));
      expect(DefaultTextStyle.of(t.element(find.text('Trailer'))).style.color,
          Colors.white);
      expect(
          IconTheme.of(t.element(find.byIcon(Icons.play_arrow_rounded))).color,
          Colors.white);
      expect(
          1.05 / (color.computeLuminance() + .05), greaterThanOrEqualTo(4.5));
    });
  }

  testWidgets(
      'selected poster and title push movie details, Back preserves the plan and Trailer opens the player route',
      (t) async {
    final paths = <String>[];
    useApiFixture(MockClient((request) async {
      paths.add(request.url.path);
      return http.Response(
          jsonEncode([
            {'movieId': 348, 'key': 'unplayable'},
            {
              'movieId': 348,
              'key': 'https://youtu.be/abcdefghijk',
              'official': true
            }
          ]),
          200);
    }));
    final service = UnifiedPlanFixtureService();
    final router = await openPlan(t, service);
    for (final link in [find.byType(PlanPoster), find.text('Alien').first]) {
      await t.tap(link);
      await t.pumpAndSettle();
      expect(find.text('/movies/348?source=watch_plan'), findsOneWidget);
      router.pop();
      await t.pumpAndSettle();
      expect(find.text('Watch plan'), findsOneWidget);
    }
    expect(paths, ['/movies/348/trailers']);
    final context = t.element(find.text('Trailer'));
    final route = ModalRoute.of(context)!;
    await t.tap(find.text('Trailer'));
    await t.pump();
    expect(route.isCurrent, isFalse);
    // Dismiss during the transition, before initializing the native WebView.
    Navigator.of(context, rootNavigator: true).pop();
    await t.pumpAndSettle();
    await t.pump(const Duration(milliseconds: 200));
    expect(route.isCurrent, isTrue);
    expect(service.changes, isEmpty);
    expect(service.logs, isEmpty);
  });

  testWidgets('opening a film from the voting sheet preserves unsaved picks',
      (t) async {
    final paths = <String>[];
    useApiFixture(MockClient((request) async {
      paths.add(request.url.path);
      return http.Response(
          request.url.path.contains('/129/') ? '[{"key":"abcdefghijk"}]' : '[]',
          200);
    }));
    final service = UnifiedPlanFixtureService(initial: {
      ...unifiedPlanJson(),
      'selectedMovieId': null,
      'confirmed': false,
      'films': [
        {'id': 348, 'title': 'Alien'},
        {'id': 129, 'title': 'The Odyssey'}
      ]
    });
    final router = await openPlan(t, service);
    expect(paths, isEmpty);
    expect(find.text('Trailer'), findsNothing);
    await t.ensureVisible(find.text('Film'));
    await t.tap(find.text('Film'));
    await t.pumpAndSettle();
    expect(find.text('Trailer'), findsOneWidget);
    await t.tap(find.byType(Checkbox).last);
    await t.pumpAndSettle();
    await t.tap(find.text('The Odyssey'));
    await t.pumpAndSettle();
    expect(find.text('/movies/129?source=watch_plan'), findsOneWidget);
    router.pop();
    await t.pumpAndSettle();
    expect(t.widget<Checkbox>(find.byType(Checkbox).last).value, isTrue);
    expect(service.changes, isEmpty);
    expect(paths,
        unorderedEquals(['/movies/348/trailers', '/movies/129/trailers']));
    await t.tap(find.text('Save my picks'));
    await t.pumpAndSettle();
    expect(service.changes.single['movieIds'], unorderedEquals([348, 129]));
  });

  testWidgets('late, mismatched, invalid and unavailable trailers stay hidden',
      (t) async {
    final pending = Completer<http.Response>();
    useApiFixture(MockClient((request) async {
      if (request.url.path.contains('/348/')) return pending.future;
      if (request.url.path.contains('/129/')) {
        return http.Response(
            '[{"key":"bad"},{"movieId":348,"key":"abcdefghijk"}]', 200);
      }
      return http.Response('{}', 404);
    }));
    Future<void> show(int id) async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: PlanTrailerButton(movieId: id, title: 'Film'))));
      await t.pumpAndSettle();
      expect(find.text('Trailer'), findsNothing);
    }

    await show(348);
    await show(129);
    pending.complete(http.Response('[{"key":"abcdefghijk"}]', 200));
    await t.pumpAndSettle();
    expect(find.text('Trailer'), findsNothing);
    await show(123);
  });

  for (final (size, scale) in [
    (const Size(320, 568), 2.0),
    (const Size(844, 390), 1.3),
    (const Size(834, 1194), 1.0)
  ]) {
    testWidgets('movie actions fit $size at text scale $scale', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      useApiFixture(MockClient(
          (_) async => http.Response('[{"key":"abcdefghijk"}]', 200)));
      final service = UnifiedPlanFixtureService(initial: {
        ...unifiedPlanJson(solo: true),
        'films': [
          {'id': 348, 'title': 'Spider-Man: No Way Home'}
        ]
      });
      await openPlan(t, service, scale: scale);
      await t.ensureVisible(find.text('Trailer'));
      await t.pumpAndSettle();
      expect(find.text('Trailer').hitTestable(), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
