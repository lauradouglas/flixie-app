import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_log_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/write_review_sheet.dart';
import 'package:flixie_app/features/watch_plans/presentation/controllers/unified_watch_plan_controller.dart';
import 'package:flixie_app/features/watch_plans/presentation/pages/unified_watch_plans_page.dart';
import 'package:flixie_app/features/watch_plans/data/unified_plan_reminders.dart';
import '../../support/api_fixture.dart';
import '../../support/unified_plan_fixture.dart';
import '../../support/watchlist_auth.dart';

class _RefreshFailureAuth extends TestAuth {
  @override
  void markActivityChanged() => throw StateError('Fixture refresh unavailable');
}

Future<void> openPlan(WidgetTester t, UnifiedPlanFixtureService service,
    {TestAuth? auth}) async {
  SharedPreferences.setMockInitialValues({});
  final viewer = auth ?? TestAuth();
  addTearDown(viewer.dispose);
  final router = GoRouter(routes: [
    GoRoute(
        path: '/',
        builder: (_, __) =>
            UnifiedWatchPlansPage(id: 'example-plan', service: service)),
  ]);
  addTearDown(router.dispose);
  await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
      value: viewer,
      child:
          MaterialApp.router(theme: AppTheme.darkTheme, routerConfig: router)));
  await t.pumpAndSettle();
}

Finder rating(int n) => find.byWidgetPredicate(
    (w) => w is Semantics && w.properties.label == 'Rate $n out of 10');

void main() {
  setUp(() {
    useApiFixture(MockClient((r) async {
      if (r.method == 'GET' && r.url.path == '/movies/id/348') {
        return http.Response(
            jsonEncode({
              'id': 348,
              'title': 'Alien',
              'releaseDate': '1979-05-25',
              'status': 'Released'
            }),
            200);
      }
      throw StateError('Unexpected fixture request: ${r.method} ${r.url.path}');
    }));
  });

  testWidgets(
      'Already seen rates today without changing the schedule or reporting a friend',
      (t) async {
    final service = UnifiedPlanFixtureService(
        initial: unifiedPlanJson(timed: true)..['confirmed'] = false);
    await openPlan(t, service);
    await t.ensureVisible(find.text('Already seen'));
    await t.tap(find.text('Already seen'));
    await t.pumpAndSettle();
    expect(find.textContaining('Today · Only your watch'), findsOneWidget);
    expect(service.logs, isEmpty);
    await t.tap(rating(8));
    await t.pump();
    await t.tap(find.text('Save watch'));
    await t.pumpAndSettle();
    final log = service.logs.single;
    expect(log['rating'], 8);
    expect(
        DateUtils.isSameDay(
            DateTime.parse(log['watchedAt'] as String).toLocal(),
            DateTime.now()),
        isTrue);
    expect(log['attendance'], isEmpty);
    expect(service.value.schedule!.at.year, 2099);
    expect(service.value.person('jamie')!.logged, isFalse);
    expect(service.value.isPastFor('viewer'), isTrue);
    expect(find.text('Already seen'), findsNothing);
    expect(unifiedPlanNeedsReminders(service.value, 'viewer'), isFalse);
  });

  for (final place in ['cinema', 'home', 'separately']) {
    testWidgets(
        '$place keeps early actual dates distinct from the planned schedule',
        (t) async {
      final chosenDate = DateTime.now().subtract(const Duration(days: 2));
      final json = unifiedPlanJson(timed: true);
      json['where'] = {
        'kind': place,
        'hostId': place == 'home' ? 'viewer' : null,
        'venue': ''
      };
      json['firstWatch'] = {
        'userId': 'jamie',
        'watchedAt': chosenDate.toIso8601String()
      };
      (json['people'] as List)[1]
          .addAll({'logged': true, 'watchEntryId': 'jamie-watch'});
      final service = UnifiedPlanFixtureService(initial: json);
      await openPlan(t, service);
      expect(unifiedPlanNeedsReminders(service.value, 'viewer'),
          place == 'separately');
      expect(find.textContaining('Watched on'),
          place == 'separately' ? findsNothing : findsOneWidget);
      if (place != 'separately') {
        await t.scrollUntilVisible(
            find.textContaining('Originally planned:'), 160,
            scrollable: find.byType(Scrollable).first);
        expect(find.textContaining('Originally planned:'), findsOneWidget);
      }
      await t.tap(find.text('Log my watch'));
      await t.pumpAndSettle();
      if (place == 'home') {
        // The suggestion is editable; the viewer can still keep an unknown date.
        await t.tap(find.text('Date unsure'));
        await t.pump();
      }
      await t.ensureVisible(rating(9));
      await t.tap(rating(9));
      await t.pump();
      await t.tap(find.text('Save watch'));
      await t.pumpAndSettle();
      final raw = service.logs.single['watchedAt'];
      if (place == 'home') {
        expect(raw, isNull);
      } else {
        final actual = DateTime.parse(raw as String);
        expect(actual,
            place == 'cinema' ? chosenDate.toUtc() : isNot(chosenDate.toUtc()));
      }
      expect(service.value.firstWatch!.userId, 'jamie');
      expect(service.value.schedule!.at.year, 2099);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets(
      'unknown first watch date stays unknown in the suggested personal entry',
      (t) async {
    final json = unifiedPlanJson()
      ..['firstWatch'] = {'userId': 'jamie', 'watchedAt': null};
    final service = UnifiedPlanFixtureService(initial: json);
    await openPlan(t, service);
    expect(find.text('Watched · date unsure'), findsOneWidget);
    await t.tap(find.text('Log my watch'));
    await t.pumpAndSettle();
    expect(find.text('Date unknown'), findsOneWidget);
    await t.tap(find.text('Save watch'));
    await t.pumpAndSettle();
    expect(service.logs.single['watchedAt'], isNull);
  });

  for (final mode in ['flexible', 'date', 'timed']) {
    testWidgets(
        '$mode plan can be rated early without waiting for its scheduled date',
        (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final service = UnifiedPlanFixtureService(
          initial: unifiedPlanJson(
              solo: true, dateOnly: mode == 'date', timed: mode == 'timed'));
      final schedule = service.value.schedule?.at;
      await openPlan(t, service);
      await t.tap(find.text('Log my watch'));
      await t.pumpAndSettle();
      await t.ensureVisible(rating(9));
      await t.tap(rating(9));
      await t.pump();
      await t.ensureVisible(find.text('Recommend'));
      await t.tap(find.text('Recommend'));
      await t.pump();
      await t.tap(find.text('Save watch'));
      await t.pumpAndSettle();
      expect(service.logs, hasLength(1));
      final date = DateTime.parse(service.logs.single['watchedAt'] as String);
      expect(date.isAfter(DateTime.now()), isFalse);
      if (schedule != null) expect(date.isBefore(schedule), isTrue);
      expect(service.logs.single['rating'], 9);
      expect(service.logs.single['recommended'], true);
      expect(service.value.schedule?.at, schedule,
          reason: 'early personal logging does not reschedule everyone');
      expect(find.byType(RewatchLogSheet), findsNothing);
      expect(find.text('Your watch is logged'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets(
      'a plan save error stays actionable and retains rating, note and review choice for retry',
      (t) async {
    t.view.physicalSize = const Size(430, 932);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final service = UnifiedPlanFixtureService()
      ..logError = const ApiException(
          statusCode: 409,
          message: 'The plan’s film changed. Refresh before logging.');
    await openPlan(t, service);
    await t.tap(find.text('Log my watch'));
    await t.pumpAndSettle();
    await t.ensureVisible(rating(9));
    await t.tap(rating(9));
    await t.pump();
    final note = find.widgetWithText(TextField, 'Diary note (optional)');
    await t.ensureVisible(note);
    await t.enterText(note, 'Watched earlier with Jamie');
    await t.ensureVisible(find.text('Write a review next'));
    await t.tap(find.text('Write a review next'));
    await t.pump();
    await t.tap(find.text('Save & write review'));
    await t.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byType(RewatchLogSheet),
            matching:
                find.text('The plan’s film changed. Refresh before logging.')),
        findsOneWidget);
    expect(find.text('9 / 10'), findsOneWidget);
    expect(t.widget<TextField>(note).controller!.text,
        'Watched earlier with Jamie');
    expect(find.byType(WriteReviewSheet), findsNothing);
    service.logError = null;
    await t.tap(find.text('Save & write review'));
    await t.pumpAndSettle();
    final editor = t.widget<WriteReviewSheet>(find.byType(WriteReviewSheet));
    expect(editor.watchEntryId, 'fixture-viewer-watch');
    expect(editor.initialRating, 9);
    expect(editor.movieId, 348);
    expect(service.logs.last['notes'], 'Watched earlier with Jamie');
    expect(service.value.person('jamie')!.logged, false,
        reason: 'only the viewer is logged');
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'a failed follow-up refresh cannot turn the persisted rating into a failed save',
      (t) async {
    final service =
        UnifiedPlanFixtureService(initial: unifiedPlanJson(solo: true));
    await openPlan(t, service, auth: _RefreshFailureAuth());
    await t.tap(find.text('Log my watch'));
    await t.pumpAndSettle();
    await t.ensureVisible(rating(9));
    await t.tap(rating(9));
    await t.pump();
    await t.tap(find.text('Save watch'));
    await t.pumpAndSettle();
    expect(service.logs.single['rating'], 9);
    expect(find.byType(RewatchLogSheet), findsNothing);
    expect(find.text('Your watch is logged'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'a logged plan opens the exact own review, including its title and spoiler setting',
      (t) async {
    final json = unifiedPlanJson();
    (json['people'] as List)[0]
        .addAll({'logged': true, 'watchEntryId': 'fixture-viewer-watch'});
    useApiFixture(MockClient((r) async {
      expect(r.url.path, '/users/viewer/movie/348/watches');
      return http.Response(
          jsonEncode([
            {
              'id': 'different-rewatch',
              'userId': 'viewer',
              'movieId': 348,
              'removed': false
            },
            {
              'id': 'fixture-viewer-watch',
              'userId': 'viewer',
              'movieId': 348,
              'rating': 9,
              'removed': false,
              'reviews': [
                {
                  'title': 'Perfect tension',
                  'body': 'The quiet moments work.',
                  'containsSpoilers': true
                }
              ]
            },
          ]),
          200);
    }));
    await openPlan(t, UnifiedPlanFixtureService(initial: json));
    await t.scrollUntilVisible(find.text('Write or edit review'), 180,
        scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Write or edit review'));
    await t.pumpAndSettle();
    final editor = t.widget<WriteReviewSheet>(find.byType(WriteReviewSheet));
    expect(editor.watchEntryId, 'fixture-viewer-watch');
    expect(editor.initialRating, 9);
    expect(editor.initialTitle, 'Perfect tension');
    expect(editor.initialContainsSpoilers, true);
    expect(t.takeException(), isNull);
  });

  test(
      'propagating save failure preserves the typed error and releases busy state',
      () async {
    final c = UnifiedWatchPlanController(
        viewer: 'viewer', service: UnifiedPlanFixtureService());
    addTearDown(c.dispose);
    const error = ApiException(
        statusCode: 422, message: 'Choose a date on or before today.');
    await expectLater(c.run(() async => throw error, rethrowErrors: true),
        throwsA(same(error)));
    expect(c.busy, false);
    expect(c.error, error.message);
  });
}
