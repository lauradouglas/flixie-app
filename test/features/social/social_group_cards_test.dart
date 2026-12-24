import 'dart:convert';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/social/data/social_groups_service.dart';
import 'package:flixie_app/features/social/presentation/controllers/social_groups_controller.dart';
import 'package:flixie_app/features/social/presentation/widgets/social_groups_view.dart';
import 'package:flixie_app/models/group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import '../../../patrol_test/support/runtime_database_fixture.dart';
import '../../support/api_fixture.dart';
import 'social_controllers_test.dart' show SocialAuth;

Map<String, dynamic> cards() => {
      'groups': [
        {
          'id': 'alien',
          'name': 'Alien Fans',
          'ownerId': 'viewer',
          'description': 'Space horror',
          'memberCount': 12,
          'memberPreview': [
            for (var i = 0; i < 5; i++)
              {
                'memberId': 'fan-$i',
                'groupId': 'alien',
                'inviteStatus': 'ACCEPTED',
                'user': {
                  'username': 'Fan $i',
                  'profileBadges': [
                    if (i == 1) {'badge': 'EARLY_ADOPTER'}
                  ]
                }
              }
          ]
        }
      ],
      'invites': [
        {
          'id': 'odyssey',
          'name': 'Odyssey Club',
          'ownerId': 'alex',
          'invitedByUsername': 'Alex'
        }
      ]
    };

void main() {
  const path = '/groups/user/viewer?view=social';

  testWidgets(
      'Groups shows the full count, five avatars and an invite without reading the inbox',
      (tester) async {
    final auth = SocialAuth();
    addTearDown(auth.dispose);
    final analytics = AnalyticsController(
        backend: RuntimeAnalyticsBackend(),
        consentStore: RuntimeAnalyticsConsentStore());
    await analytics.initialize();
    addTearDown(analytics.dispose);
    final requests = <String>[];
    useApiFixture(MockClient((request) async {
      final url = request.url;
      requests.add(
          '${request.method} ${url.path}${url.hasQuery ? '?${url.query}' : ''}');
      if (request.method == 'GET') {
        return http.Response(jsonEncode(cards()), 200);
      }
      expect(jsonDecode(request.body), {'inviteStatus': 'DECLINED'});
      return http.Response('{}', 200);
    }));
    await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
        ],
        child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(body: SocialGroupsView()))));
    await tester.pumpAndSettle();
    expect(requests, ['GET $path']);
    expect(find.text('12 members'), findsOneWidget);
    expect(find.text('+7'), findsOneWidget);
    final avatars = tester
        .widgetList<ProfileAvatarView>(find.byType(ProfileAvatarView))
        .toList();
    expect(avatars, hasLength(5));
    expect(avatars[0].profileBadges, isEmpty);
    expect(avatars[1].profileBadges, ['EARLY_ADOPTER']);
    expect(auth.groups!.single.id, 'alien');
    expect(auth.groups!.single.members, isNull);
    await tester.tap(find.text('View'));
    await tester.pumpAndSettle();
    expect(find.text('Invited by @Alex', findRichText: true), findsOneWidget);
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    expect(find.text('No pending invites'), findsOneWidget);
    expect(requests,
        ['GET $path', 'PUT /groups/odyssey/members/viewer/inviteStatus']);
    expect(auth.groups!.single.id, 'alien');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  test(
      'creating a group keeps pending invitations out of the shared cache until accepted',
      () async {
    final auth = SocialAuth();
    addTearDown(auth.dispose);
    final controller = SocialGroupsController(auth: auth);
    addTearDown(controller.dispose);
    useApiFixture(
        MockClient((_) async => http.Response(jsonEncode(cards()), 200)));
    await controller.load();
    controller.addCreated(
        const Group(id: 'new', name: 'Obsession', ownerId: 'viewer'));
    expect(controller.inviterFor('odyssey'), 'Alex');
    expect(auth.groups!.map((g) => g.id), ['alien', 'new']);
    controller.resolveInvite('odyssey', accepted: true);
    expect(controller.inviterFor('odyssey'), isNull);
    expect(auth.groups!.map((g) => g.id), ['alien', 'odyssey', 'new']);
  });

  test('empty card results and denied access never start a legacy lookup',
      () async {
    final reads = <Uri>[];
    useApiFixture(MockClient((request) async {
      reads.add(request.url);
      return reads.length == 1
          ? http.Response('{"groups":[],"invites":[]}', 200)
          : http.Response('{"message":"Denied"}', 403);
    }));
    const service = SocialGroupsService();
    expect((await service.load('viewer')).groups, isEmpty);
    await expectLater(service.load('viewer'), throwsA(isA<ApiException>()));
    expect(reads.map((url) => '${url.path}?${url.query}'), [path, path]);
  });

  test(
      'older list responses still resolve inbox invitations and keep their update IDs',
      () async {
    final reads = <String>[];
    useApiFixture(MockClient((request) async {
      reads.add(request.url.path);
      if (reads.length == 1) return http.Response('[]', 200);
      return http.Response(
          jsonEncode([
            {
              'id': 'notice',
              'userId': 'viewer',
              'type': 'GROUP_INVITE',
              'message': 'Group invite',
              'data': {'groupId': 'odyssey'},
              'link': {
                'request': {
                  'requester': {'username': 'Alex'},
                  'group': {'name': 'Odyssey Club'}
                }
              }
            }
          ]),
          200);
    }));
    final result = await const SocialGroupsService().load('viewer');
    expect(reads, ['/groups/user/viewer', '/notifications/user/viewer']);
    expect(result.groups.single.name, 'Odyssey Club');
    expect(result.confirmed, isEmpty);
    expect(result.pending['odyssey']!.memberId, 'viewer');
    expect(result.notifications['odyssey']!.id, 'notice');
  });
}
