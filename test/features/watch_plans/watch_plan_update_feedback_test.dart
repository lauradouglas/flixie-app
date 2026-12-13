import 'dart:async';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/features/watch_plans/models/unified_watch_plan.dart';
import 'package:flixie_app/features/watch_plans/presentation/pages/unified_watch_plans_page.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/shared/plan_summary_rows.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/unified_plan_fixture.dart';
import '../../support/watchlist_auth.dart';
import '../sharing/fixture.dart';

const notificationNotice =
    'The others in this plan will be notified. The organiser still needs to confirm the change.';

class FeedbackPlanService extends UnifiedPlanFixtureService {
  FeedbackPlanService({super.initial});
  Completer<void>? writeGate;
  bool failChange = false;
  int attempts = 0;

  @override
  Future<UnifiedWatchPlan> change(
      UnifiedWatchPlan plan, Map<String, dynamic> change) async {
    attempts++;
    await writeGate?.future;
    if (failChange) throw StateError('Fixture unavailable');
    return super.change(plan, change);
  }
}

void main() {
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);
  tearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);
  testWidgets(
      'adding a date explains notifications and confirms only after saving',
      (t) async {
    final service =
        FeedbackPlanService(initial: unifiedPlanJson()..['confirmed'] = false)
          ..writeGate = Completer<void>();
    await openFeedbackPlan(t, service);
    await openPlanRow(t, Icons.calendar_today_outlined);
    expect(find.text(notificationNotice), findsOneWidget);
    expect(find.text('Done'), findsNothing);
    await t.tap(find.text('A date'));
    await t.pumpAndSettle();
    await t.tap(find.text('Send suggestion'));
    await t.pump(const Duration(milliseconds: 400));
    expect(service.attempts, 1);
    expect(find.byType(FlixieToast), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(
        t
            .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator))
            .semanticsLabel,
        'Saving plan update');
    service.writeGate!.complete();
    await t.pumpAndSettle();
    expect(find.text('Date suggested.'), findsOneWidget);
    expect(service.changes.single['schedule']['dateOnly'], isTrue);
    expect(service.value.confirmed, isFalse);
    expect(service.value.proposal, isNotNull);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'a cinema update confirms the suggestion without changing the agreed arrangement',
      (t) async {
    final service = FeedbackPlanService(initial: unifiedPlanJson(timed: true));
    await openFeedbackPlan(t, service);
    await openPlanRow(t, Icons.theaters_outlined);
    expect(find.text(notificationNotice), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Fictional Belfast cinema');
    await t.tap(find.text('Send suggestion'));
    await t.pumpAndSettle();
    expect(find.text('Location suggested.'), findsOneWidget);
    expect(service.value.where.venue, 'Example cinema');
    expect(service.value.proposal!.where.venue, 'Fictional Belfast cinema');
    expect(find.text('Proposed change'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final where in [false, true]) {
    testWidgets(
        'unchanged ${where ? 'place' : 'time'} does not send another update',
        (t) async {
      final service =
          FeedbackPlanService(initial: unifiedPlanJson(timed: true));
      await openFeedbackPlan(t, service);
      await openPlanRow(
          t, where ? Icons.theaters_outlined : Icons.calendar_today_outlined);
      await t.tap(find.text('Send suggestion'));
      await t.pumpAndSettle();
      expect(service.attempts, 0);
      expect(service.value.proposal, isNull);
      expect(find.text('No changes to save.'), findsOneWidget);
    });
    testWidgets(
        'closing the ${where ? 'place' : 'date'} editor does not save or announce success',
        (t) async {
      final service = FeedbackPlanService();
      await openFeedbackPlan(t, service);
      await openPlanRow(
          t, where ? Icons.theaters_outlined : Icons.calendar_today_outlined);
      if (where) {
        await t.enterText(find.byType(TextField), 'Unsent cinema');
      } else {
        await t.tap(find.text('A date'));
      }
      await t.tap(find.byTooltip('Close'));
      await t.pumpAndSettle();
      expect(service.attempts, 0);
      expect(find.byType(FlixieToast), findsNothing);
    });
  }

  testWidgets(
      'a failed update shows failure and keeps the existing arrangement',
      (t) async {
    final service = FeedbackPlanService()..failChange = true;
    await openFeedbackPlan(t, service);
    await openPlanRow(t, Icons.theaters_outlined);
    await t.enterText(find.byType(TextField), 'Unsent cinema');
    await t.tap(find.text('Send suggestion'));
    await t.pumpAndSettle();
    expect(find.text('Change not saved.'), findsOneWidget);
    expect(find.text('Location suggested.'), findsNothing);
    expect(service.value.where.venue, 'Example cinema');
    expect(service.value.proposal, isNull);
  });

  testWidgets('solo changes do not claim anyone else is notified', (t) async {
    final service = FeedbackPlanService(initial: unifiedPlanJson(solo: true));
    await openFeedbackPlan(t, service);
    await openPlanRow(t, Icons.calendar_today_outlined);
    expect(find.text(notificationNotice), findsNothing);
    expect(
        find.text(
            'Saves a suggestion for your plan. Confirm it when you’re ready to apply the change.'),
        findsOneWidget);
    await t.tap(find.text('A date'));
    await t.pumpAndSettle();
    await t.tap(find.text('Save suggestion'));
    await t.pumpAndSettle();
    expect(find.text('Date suggested.'), findsOneWidget);
    expect(service.changes, hasLength(1));
  });

  testWidgets('a late save cannot announce the previous account’s update',
      (t) async {
    final service = FeedbackPlanService()..writeGate = Completer<void>();
    final auth = ShareAuth()..id = 'viewer';
    await openFeedbackPlan(t, service, auth: auth);
    await openPlanRow(t, Icons.theaters_outlined);
    await t.enterText(find.byType(TextField), 'Fictional cinema');
    await t.tap(find.text('Send suggestion'));
    await t.pump(const Duration(milliseconds: 400));
    auth.change(null);
    await t.pumpAndSettle();
    service.writeGate!.complete();
    await t.pumpAndSettle();
    expect(find.text('Sign in to use Watch Plans.'), findsOneWidget);
    expect(find.byType(FlixieToast), findsNothing);
  });

  testWidgets('confirming an agreed change has its own completion feedback',
      (t) async {
    final json = unifiedPlanJson(timed: true);
    json['proposal'] = {
      'id': 'agreed-change',
      'where': json['where'],
      'schedule': {'at': '2099-11-15T12:00:00Z', 'dateOnly': true},
      'approvals': ['viewer', 'jamie']
    };
    final service = FeedbackPlanService(initial: json);
    await openFeedbackPlan(t, service);
    await t.ensureVisible(find.text('Confirm change'));
    await t.tap(find.text('Confirm change'));
    await t.pumpAndSettle();
    expect(find.text('Change confirmed.'), findsOneWidget);
    expect(service.value.proposal, isNull);
  });

  for (final keyboard in [
    (size: const Size(390, 844), scale: 1.0, inset: 336.0),
    (size: const Size(320, 640), scale: 2.0, inset: 290.0),
    (size: const Size(844, 390), scale: 1.0, inset: 170.0),
  ]) {
    testWidgets(
        'location editing and sending remain reachable above keyboard at $keyboard',
        (t) async {
      final service = FeedbackPlanService();
      await openFeedbackPlan(t, service,
          scale: keyboard.scale, size: keyboard.size);
      await openPlanRow(t, Icons.theaters_outlined);
      final field = find.byType(TextField);
      await t.ensureVisible(field);
      await t.pumpAndSettle();
      await t.tap(field);
      await t.pump();
      t.view.viewInsets = FakeViewPadding(bottom: keyboard.inset);
      await t.pumpAndSettle();
      await t.enterText(field, 'Fictional cinema');
      await t.pumpAndSettle();
      final keyboardTop = keyboard.size.height - keyboard.inset;
      final input = find.byType(EditableText);
      expect(t.getRect(input).bottom, lessThanOrEqualTo(keyboardTop));
      final send = find.text('Send suggestion');
      await t.ensureVisible(send);
      await t.pumpAndSettle();
      expect(t.getRect(send).bottom, lessThanOrEqualTo(keyboardTop));
      await t.tap(send);
      await t.pumpAndSettle();
      expect(service.changes.single['where']['venue'], 'Fictional cinema');
      expect(t.takeException(), isNull);
    });
  }

  for (final scenario in [
    (size: const Size(320, 640), scale: 2.0),
    (size: const Size(430, 932), scale: 1.0),
    (size: const Size(844, 390), scale: 2.0),
    (size: const Size(834, 1194), scale: 2.0),
  ]) {
    testWidgets('notification notice and action fit on $scenario', (t) async {
      final service = FeedbackPlanService();
      await openFeedbackPlan(t, service,
          scale: scenario.scale, size: scenario.size);
      await openPlanRow(t, Icons.calendar_today_outlined);
      expect(find.text(notificationNotice), findsOneWidget);
      final send = find.text('Send suggestion');
      await t.ensureVisible(send);
      expect(t.getRect(send).bottom, lessThanOrEqualTo(scenario.size.height));
      expect(t.takeException(), isNull);
    });
  }
}

Future<void> openFeedbackPlan(WidgetTester t, FeedbackPlanService service,
    {AuthProvider? auth,
    double scale = 1,
    Size size = const Size(390, 844)}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  addTearDown(t.view.reset);
  final viewer = auth ?? TestAuth();
  addTearDown(viewer.dispose);
  final router = GoRouter(routes: [
    GoRoute(
        path: '/',
        builder: (_, __) =>
            UnifiedWatchPlansPage(id: 'example-plan', service: service))
  ]);
  addTearDown(router.dispose);
  await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
      value: viewer,
      child: MaterialApp.router(
          theme: AppTheme.lightTheme.copyWith(platform: TargetPlatform.iOS),
          routerConfig: router,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!))));
  await t.pumpAndSettle();
}

Future<void> openPlanRow(WidgetTester t, IconData icon) async {
  final row =
      find.byWidgetPredicate((w) => w is PlanSummaryRow && w.icon == icon);
  await t.scrollUntilVisible(row, 140,
      scrollable: find
          .descendant(
              of: find.byType(ListView).first,
              matching: find.byType(Scrollable))
          .first);
  await t.pumpAndSettle();
  await t.tap(row);
  await t.pumpAndSettle();
}
