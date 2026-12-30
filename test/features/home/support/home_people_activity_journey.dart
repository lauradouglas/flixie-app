import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/safety/safety_service.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_friends_section.dart';
import 'package:flixie_app/features/profile/presentation/widgets/activity_tile.dart';
import 'package:flixie_app/features/social/data/activity_state_batch.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import '../../../support/film_guidance_fixture.dart';
import 'home_activity_fixture.dart';

/// Real Home preview -> existing spoiler-aware sheet and separate profile route.
/// Fictional identity and mocked I/O; no account or database writes.
Future<void> runHomePeopleActivityJourney(WidgetTester t) async {
  final auth = GuidanceAuth();
  String? mine;
  final mutations = <String?>[];
  final client = MockClient((request) async {
    if (request.method == 'PUT') {
      mine = jsonDecode(request.body)['reaction'] as String?;
      mutations.add(mine);
      return http.Response(
          jsonEncode({
            'counts': {if (mine != null) mine!: 1},
            'mine': mine
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    }
    if (request.url.path == '/community/activity-state') {
      return http.Response(
          jsonEncode({
            'items': [
              for (final target in jsonDecode(request.body)['targets'] as List)
                {
                  ...target,
                  'commentCount': 2,
                  'reactions': {
                    'counts': {if (mine != null) mine!: 1},
                    'mine': mine
                  }
                }
            ]
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    }
    return http.Response('{"items":[]}', 200);
  });
  ApiClient.useClientForTesting(client);
  final router = GoRouter(routes: [
    GoRoute(
        path: '/',
        builder: (_, __) => Scaffold(
                body: SafeArea(
                    child: SingleChildScrollView(
                        child: HomeFriendsSection(
              userId: auth.dbUser!.id,
              load: (_) async => [
                activityFixture(ActivityListType.movieReview,
                    spoilers: true, commentCount: 2)
              ],
            ))))),
    GoRoute(
        path: '/friends/activity/:ownerId/:type/:postId',
        builder: (_, state) => Scaffold(
            body: Text('Conversation ${state.pathParameters['postId']}'))),
    GoRoute(
        path: '/friends/:id',
        builder: (_, __) => const Scaffold(body: Text('Robin’s profile'))),
  ]);
  try {
    await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp.router(
            theme: AppTheme.darkTheme, routerConfig: router)));
    await t.pumpAndSettle();
    expect(find.text('Contains spoilers'), findsOneWidget);
    expect(find.text('An unforgettable watch'), findsNothing);
    expect(find.textContaining('The atmosphere'), findsNothing);
    await t.ensureVisible(find.byTooltip('React'));
    await t.tap(find.byTooltip('React'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Love'));
    await t.pumpAndSettle();
    expect(mutations, ['❤️']);
    await t.tap(find.byTooltip('React'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Love'));
    await t.pumpAndSettle();
    expect(mutations, ['❤️', null]);
    await t.ensureVisible(find.byTooltip('2 comments'));
    await t.tap(find.byTooltip('2 comments'));
    await t.pumpAndSettle();
    expect(find.text('Conversation fixture-movie-review'), findsOneWidget);
    router.pop();
    await t.pumpAndSettle();
    await t.tap(find.text('Read review'));
    await t.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(ActivityTile), findsNWidgets(2));
    expect(find.textContaining('The atmosphere'), findsNothing);
    final reveal = find.text('Show review · contains spoilers');
    await t.ensureVisible(reveal);
    await t.pumpAndSettle();
    await t.tap(reveal);
    await t.pumpAndSettle();
    expect(find.textContaining('The atmosphere'), findsOneWidget);
    router.pop();
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Robin'));
    await t.tap(find.text('Robin'));
    await t.pumpAndSettle();
    expect(find.text('Robin’s profile'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  } finally {
    ActivityStateBatch.clear();
    SafetyService.reset();
    ApiClient.useClientForTesting(null);
    router.dispose();
    client.close();
    auth.dispose();
  }
}
