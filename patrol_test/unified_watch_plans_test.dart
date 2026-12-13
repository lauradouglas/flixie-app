// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/plan_attendance_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:patrol/patrol.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/watch_plans/presentation/pages/unified_watch_plans_page.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/unified_plan_composer.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watch_request.dart';
import '../test/support/unified_plan_fixture.dart';
import '../test/support/watchlist_auth.dart';

void main() => patrolTest(
        'Create one shared plan for several friends and inspect the undated personal log action',
        ($) async {
      SharedPreferences.setMockInitialValues({});
      final client = MockClient((r) async => http.Response(
          jsonEncode({
            'id': 348,
            'title': 'Alien',
            'releaseDate': '1979-05-25',
            'status': 'Released'
          }),
          200));
      ApiClient.useClientForTesting(client);
      addTearDown(() {
        ApiClient.useClientForTesting(null);
        client.close();
      });
      final service = UnifiedPlanFixtureService();
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
                body: UnifiedPlanComposer(
                    viewer:
                        const WatchRequestUser(id: 'viewer', username: 'Maya'),
                    initialMovie: const MovieShort(id: 348, name: 'Alien'),
                    service: service,
                    onSaved: (_) => context.go('/plans/example-plan')))),
        GoRoute(
            path: '/plans/:id',
            builder: (_, s) => UnifiedWatchPlansPage(
                id: s.pathParameters['id'], service: service))
      ]);
      addTearDown(router.dispose);
      await $.pumpWidgetAndSettle(ChangeNotifierProvider<AuthProvider>(
          create: (_) => TestAuth(),
          child: MaterialApp.router(
              theme: AppTheme.darkTheme, routerConfig: router)));
      await $(find.text('Just me')).tap();
      await $(find.text('Friends')).tap();
      await $(find.text('Jamie')).tap();
      await $(find.text('Robin')).tap();
      await $(find.text('Done')).tap();
      await $(find.text('Send 2 invitations')).tap();
      expect(service.creates, hasLength(1));
      expect(service.creates.single['friendIds'], ['jamie', 'robin']);
      await $(find.text('Log my watch')).waitUntilVisible();
      expect(find.text('Date to decide'), findsOneWidget);
      await $(find.text('People & replies')).tap();
      await $(find.text('Jamie')).waitUntilVisible();
      expect(find.text('Joined'), findsWidgets);
      await $(find.byTooltip('Close')).tap();
      expect(find.text('Log my watch'), findsOneWidget);
      expect(service.logs, isEmpty);
      await $(find.text('Log my watch')).tap();
      await $(find.text('Who watched this time?')).waitUntilVisible();
      final jamie = find.descendant(
          of: find.byType(PlanAttendanceEditor), matching: find.text('Jamie'));
      await $.tester.ensureVisible(jamie);
      await $(jamie).tap();
      await $(find.text('Couldn’t make it')).tap();
      expect(find.text('Couldn’t make it · no log prompt'), findsOneWidget);
      await $.tester.ensureVisible(find.text('Date unsure'));
      await $(find.text('Date unsure')).tap();
      await $.tester.ensureVisible(find.text('8'));
      await $(find.text('8')).tap();
      await $(find.text('Save watch')).tap();
      await $(find.text('Your watch is logged')).waitUntilVisible();
      expect(service.logs.single['rating'], 8);
      expect(service.logs.single['watchedAt'], isNull);
      expect(service.logs.single['attendance'],
          {'viewer': 'attended', 'jamie': 'missed'});
    });
