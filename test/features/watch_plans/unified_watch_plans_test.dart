import 'package:flutter/cupertino.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/plan_attendance_editor.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/auth/notification_deep_link.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/watch_plans/presentation/pages/unified_watch_plans_page.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/shared/plan_summary_rows.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/unified_plan_composer.dart';
import 'package:flixie_app/features/watch_plans/presentation/sheets/unified_plan_sheets.dart';
import 'package:flixie_app/features/watch_plans/presentation/controllers/unified_watch_plan_controller.dart';
import 'package:flixie_app/features/watch_plans/models/unified_watch_plan.dart';
import 'package:flixie_app/features/watch_plans/data/unified_plan_reminders.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watch_request.dart';
import '../../support/watchlist_auth.dart';
import '../../support/unified_plan_fixture.dart';

Future<void> open(WidgetTester t, Widget page,
    {double scale = 1, TargetPlatform platform = TargetPlatform.iOS}) async {
  SharedPreferences.setMockInitialValues({});
  final auth = TestAuth();
  addTearDown(auth.dispose);
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, __) => page),
    GoRoute(
        path: '/plans/:id',
        builder: (_, __) => const Scaffold(body: Text('Opened plan')))
  ]);
  addTearDown(router.dispose);
  await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
      value: auth,
      child: MaterialApp.router(
          theme: AppTheme.darkTheme.copyWith(platform: platform),
          routerConfig: router,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!))));
  await t.pumpAndSettle();
}

const viewer = WatchRequestUser(
    id: 'viewer', username: 'Maya', profileBadges: ['OG_USER']);
void main() {
  testWidgets('Watch Plans guide opens the composer without creating a plan', (t) async {
    final service = UnifiedPlanFixtureService();
    await open(t, UnifiedWatchPlansPage(service: service));
    await t.tap(find.byTooltip('Watch Plans guide'));
    await t.pumpAndSettle();
    await t.tap(find.text('Make a watch plan').hitTestable());
    await t.pumpAndSettle();
    expect(find.byType(UnifiedPlanComposer), findsOneWidget);
    expect(service.creates, isEmpty);
  });

  for (final group in [false, true]) {
    testWidgets(group ? 'an existing group is saved as one group audience' : 'one friend can be recorded as already arranged', (t) async {
      final service = UnifiedPlanFixtureService();
      await open(t, Scaffold(body: UnifiedPlanComposer(viewer: viewer,
        initialMovie: const MovieShort(id: 348, name: 'Alien'),
        initialFriendId: group ? null : 'jamie', initialGroupId: group ? 'club' : null,
        service: service, onSaved: (_) {})));
      if (!group) {
        await t.ensureVisible(find.text('Already arranged'));
        await t.tap(find.byType(Switch)); await t.pumpAndSettle();
      }
      await t.tap(find.text(group ? 'Send 3 invitations' : 'Save arranged plan')); await t.pumpAndSettle();
      expect(service.creates, hasLength(1));
      expect(service.creates.single['groupId'], group ? 'club' : null);
      expect(service.creates.single['arranged'], !group);
      expect(service.creates.single['friendIds'], group ? isEmpty : ['jamie']);
    });
  }
  testWidgets(
      'Android uses a Material calendar and explicit time input in bounded sheets',
      (t) async {
    await open(t, const Scaffold(body: PlanWhenSheet()),
        platform: TargetPlatform.android);
    await t.tap(find.text('A date'));
    await t.pumpAndSettle();
    expect(find.byType(CalendarDatePicker), findsOneWidget);
    expect(find.byType(CupertinoDatePicker), findsNothing);
    await t.tap(find.text('Date & time'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Choose a time'));
    await t.tap(find.text('Choose a time'));
    await t.pumpAndSettle();
    final hour = find.widgetWithText(TextField, 'Hour'),
        minute = find.widgetWithText(TextField, 'Minute');
    expect(t.widget<TextField>(hour).controller!.text, isEmpty);
    await t.enterText(hour, '22');
    await t.enterText(minute, '15');
    await t.tap(find.text('Use time'));
    await t.pumpAndSettle();
    expect(find.textContaining('10:15'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'attendance can report someone could not make it without changing their RSVP or logging them',
      (t) async {
    final p = UnifiedWatchPlan.fromJson(unifiedPlanJson());
    Map<String, String>? report;
    await open(
        t,
        Scaffold(
            body: PlanAttendanceEditor(
                plan: p, viewer: 'viewer', onChanged: (v) => report = v)));
    await t.tap(find.text('Jamie'));
    await t.pumpAndSettle();
    await t.tap(find.text('Couldn’t make it'));
    await t.pumpAndSettle();
    expect(report!['jamie'], 'missed');
    expect(p.person('jamie')!.response, 'joined');
    expect(p.person('jamie')!.logged, false);
    expect(find.text('Couldn’t make it · no log prompt'), findsOneWidget);
  });

  testWidgets(
      'solo needs no recipient or date and keeps a failed draft for retry',
      (t) async {
    final service = UnifiedPlanFixtureService()..failSave = true;
    var saved = 0;
    await open(
        t,
        Scaffold(
            body: UnifiedPlanComposer(
                viewer: viewer,
                initialMovie: const MovieShort(id: 348, name: 'Alien'),
                service: service,
                onSaved: (_) => saved++)));
    await t.tap(find.text('Save my plan'));
    await t.pumpAndSettle();
    expect(saved, 0);
    expect(find.textContaining('Fixture save unavailable'), findsOneWidget);
    service.failSave = false;
    await t.tap(find.text('Save my plan'));
    await t.pumpAndSettle();
    expect(saved, 1);
    expect(service.creates.singleOrNull, isNull);
    expect(service.creates.last['id'], service.creates.first['id'],
        reason: 'retry retains its immutable draft identity');
    expect(service.creates.last['friendIds'], isEmpty);
    expect(service.creates.last['schedule'], isNull);
  });
  testWidgets(
      'several selected friends are saved in one shared plan',
      (t) async {
    final service = UnifiedPlanFixtureService();
    await open(
        t,
        Scaffold(
            body: UnifiedPlanComposer(
                viewer: viewer,
                initialMovie: const MovieShort(id: 348, name: 'Alien'),
                service: service,
                onSaved: (_) {})));
    await t.tap(find.text('Just me'));
    await t.pumpAndSettle();
    await t.tap(find.text('Friends'));
    await t.pumpAndSettle();
    await t.tap(find.text('Jamie'));
    await t.pump();
    await t.tap(find.text('Robin'));
    await t.pump();
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
    expect(find.text('Send 2 invitations'), findsOneWidget,
        reason: t
            .widgetList<Text>(find.byType(Text))
            .map((x) => x.data)
            .join(' | '));
    await t.tap(find.text('Send 2 invitations'));
    await t.pumpAndSettle();
    expect(service.creates, hasLength(1));
    expect(service.creates.single['friendIds'], ['jamie', 'robin']);
  });
  testWidgets(
      'people sheet preserves each user badge and never draws a final divider',
      (t) async {
    await open(
        t,
        const Scaffold(
            body: PlanSummaryRows(children: [
          PlanSummaryRow(icon: Icons.movie, title: 'Film'),
          PlanSummaryRow(icon: Icons.people, title: 'People'),
          PlanSummaryRow(icon: Icons.calendar_today, title: 'When')
        ])));
    expect(find.byType(Divider), findsNWidgets(2));
    final rows = t.widget<Column>(find
        .descendant(
            of: find.byType(PlanSummaryRows), matching: find.byType(Column))
        .first);
    expect(rows.children.last, isA<PlanSummaryRow>());
    final service = UnifiedPlanFixtureService();
    await open(t, UnifiedWatchPlansPage(id: 'example-plan', service: service));
    final avatars =
        t.widgetList<ProfileAvatarView>(find.byType(ProfileAvatarView));
    expect(
        avatars.map((a) => a.profileBadges),
        containsAll([
          ['OG_USER'],
          ['EARLY_ADOPTER']
        ]));
    await t.tap(find.text('People & replies'));
    await t.pumpAndSettle();
    expect(find.text('Jamie'), findsWidgets);
    expect(find.textContaining('Joined'), findsWidgets);
  });
  testWidgets(
      'flexible accepted plan exposes personal logging without inventing a date',
      (t) async {
    final service = UnifiedPlanFixtureService();
    await open(t, UnifiedWatchPlansPage(id: 'example-plan', service: service));
    expect(find.text('Date to decide'), findsOneWidget);
    expect(find.text('Log my watch'), findsOneWidget);
    expect(find.text('Add to calendar'), findsNothing);
    expect(service.logs, isEmpty);
  });
  testWidgets('date only and date & time require an explicit time choice',
      (t) async {
    await open(t, const Scaffold(body: PlanWhenSheet()));
    await t.tap(find.text('Date & time'));
    await t.pumpAndSettle();
    expect(find.text('Choose a time'), findsOneWidget);
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
    expect(find.text('Choose a time, or use a date without a time.'),
        findsOneWidget);
  });
  testWidgets(
      'pending invite cannot edit date/place; join explicitly carries the displayed proposal identity',
      (t) async {
    final json = unifiedPlanJson(reply: 'pending');
    json['ownerId'] = 'jamie';
    (json['people'] as List)[0]['response'] = 'pending';
    (json['people'] as List)[1]['response'] = 'joined';
    json['confirmed'] = false;
    json['proposal'] = {
      'id': '00000000-0000-4000-8000-000000000001',
      'schedule': {'at': '2099-11-14T12:00:00Z', 'dateOnly': true},
      'where': json['where'],
      'approvals': ['jamie']
    };
    final service = UnifiedPlanFixtureService(initial: json);
    await open(t, UnifiedWatchPlansPage(id: 'example-plan', service: service));
    final when = t
        .widgetList<PlanSummaryRow>(find.byType(PlanSummaryRow))
        .where((r) => r.icon == Icons.calendar_today_outlined)
        .single;
    expect(when.onTap, isNull);
    expect(find.text('Join & agree date'), findsOneWidget);
    await t.tap(find.text('Join & agree date'));
    await t.pumpAndSettle();
    expect(service.changes.single, {
      'action': 'join',
      'agreeProposalId': '00000000-0000-4000-8000-000000000001'
    });
  });
  for (final (size, scale) in [
    (const Size(320, 568), 2.0),
    (const Size(430, 932), 1.0),
    (const Size(844, 390), 2.0),
    (const Size(1024, 768), 1.5)
  ]) {
    testWidgets('detail and persistent action fit $size at $scale', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await open(
          t,
          UnifiedWatchPlansPage(
              id: 'example-plan', service: UnifiedPlanFixtureService()),
          scale: scale);
      expect(find.text('Log my watch').hitTestable(), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.drag(find.byType(ListView).first, const Offset(0, -700));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
  test(
      'late account completion cannot publish or retain a prior account’s plan',
      () async {
    final gate = Completer<UnifiedWatchPlan>();
    final service = UnifiedPlanFixtureService()..pending = gate;
    final c = UnifiedWatchPlanController(
        viewer: 'viewer', id: 'example-plan', service: service);
    final read = c.load();
    c.dispose();
    gate.complete(service.value);
    await read;
    expect(c.plan, isNull);
  });
  test(
      'flexible and late-joining plans have no schedule reminders; current confirmed consent survives a replacement proposal',
      () {
    final json = unifiedPlanJson(dateOnly: true);
    final p = UnifiedWatchPlan.fromJson(json);
    expect(unifiedPlanNeedsReminders(p, 'viewer'), true);
    json['confirmedFor'] = ['jamie'];
    expect(unifiedPlanNeedsReminders(UnifiedWatchPlan.fromJson(json), 'viewer'),
        false);
    expect(
        unifiedPlanNeedsReminders(
            UnifiedWatchPlan.fromJson(unifiedPlanJson()), 'viewer'),
        false);
    expect(
        notificationDeepLinkPath({
          'simplePlanId': 'example-plan',
          'route': '/plans',
          'type': 'MOVIE_WATCH_REQUEST'
        }),
        '/plans/example-plan');
  });
}
