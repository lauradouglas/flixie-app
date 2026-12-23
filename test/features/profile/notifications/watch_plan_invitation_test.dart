import 'dart:convert';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/navigation/current_route.dart';
import 'package:flixie_app/features/profile/presentation/pages/notification_screen.dart';
import 'package:flixie_app/features/watch_plans/presentation/pages/unified_watch_plans_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import '../../../support/api_fixture.dart';
import '../../../support/unified_plan_fixture.dart';
import 'journey.dart';

void main() {
  testWidgets(
      'View plan and an invitation open their own plans for the same film',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = InboxAuth()..id = 'jamie';
    addTearDown(auth.dispose);
    final plan = unifiedPlanJson(reply: 'pending')
      ..['confirmed'] = false
      ..['confirmedFor'] = [];
    final scheduled = unifiedPlanJson(timed: true)..['id'] = 'cinema-plan';
    Map<String, dynamic> notice(String id, String event, String planId) => {
          'id': id,
          'userId': 'jamie',
          'type': 'MOVIE_WATCH_REQUEST',
          'event': event,
          'action': 'RECEIVED',
          'read': false,
          'senderUser': {'id': 'viewer', 'username': 'Maya'},
          'data': {
            'category': 'WATCH_PLAN',
            'simplePlanId': planId,
            'watchPlanId': planId,
            'route': '/plans/$planId',
            'mediaTitle': 'Alien',
          },
        };
    final invitation = notice('invite', 'PLAN_INVITED', 'example-plan');
    final update = notice('update', 'PLAN_SCHEDULED', 'cinema-plan');
    final items = [invitation, update];
    useApiFixture(MockClient((request) async {
      switch (request.url.path) {
        case '/notifications/user/jamie':
          return http.Response(
              jsonEncode({
                'items': items,
                'unreadCount': items.where((n) => n['read'] == false).length,
              }),
              200);
        case '/notifications/update':
          final body = jsonDecode(request.body);
          final item = items.singleWhere((n) => n['id'] == body['id']);
          item['read'] = body['read'];
          return http.Response(jsonEncode(item), 200);
        case '/watch-plans/cinema-plan':
          return http.Response(jsonEncode(scheduled), 200);
        case '/watch-plans/example-plan':
          return http.Response(jsonEncode(plan), 200);
        case '/movies/348/trailers':
          return http.Response('[]', 200);
        default:
          throw StateError('Unexpected request ${request.url}');
      }
    }));
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __) => const NotificationScreen()),
      GoRoute(
          path: '/plans/:planId',
          builder: (_, state) =>
              UnifiedWatchPlansPage(id: state.pathParameters['planId'])),
      GoRoute(
          path: '/watch-requests/:requestId',
          builder: (_, __) => const Scaffold()),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp.router(
            theme: AppTheme.darkTheme, routerConfig: router)));
    await tester.pumpAndSettle();

    expect(find.text('Alien'), findsNWidgets(2));
    await tester.ensureVisible(find.text('View plan'));
    await tester.tap(find.text('View plan'));
    await tester.pumpAndSettle();
    expect(currentRouterUri(router).path, '/plans/cinema-plan');
    expect(find.text('Plan confirmed'), findsOneWidget);
    expect(update['read'], isTrue);
    expect(invitation['read'], isFalse);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('View plan'), findsNothing);

    for (final target in ['View invitation', 'Alien']) {
      await tester.tap(find.text(target));
      await tester.pumpAndSettle();
      expect(currentRouterUri(router).path, '/plans/example-plan');
      expect(find.text('You’re invited'), findsOneWidget);
      expect(find.text('Join plan').hitTestable(), findsOneWidget);
      expect(find.text('Not this time').hitTestable(), findsOneWidget);
      expect(invitation['read'], isTrue);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('View invitation'), findsOneWidget);
    }
  });
}
