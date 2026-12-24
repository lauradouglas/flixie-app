import 'dart:async';

import 'package:flixie_app/features/social/data/group_service.dart';
import 'package:flixie_app/features/social/data/social_groups_service.dart';
import 'package:flixie_app/features/social/data/watch_requests_service.dart';
import 'package:flixie_app/features/watch_plans/presentation/controllers/group_watch_plan_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import '../../../patrol_test/support/group_watch_plan_fixture.dart';
import '../../support/api_fixture.dart';

void main() {
  const viewer = GroupWatchPlanFixture.viewer;
  const path = '/groups/user/$viewer';
  test(
      'older servers reuse the group list and read the inbox once, including empty groups',
      () async {
    final api = GroupWatchPlanFixture();
    final reads = <String>[];
    useApiFixture(MockClient((request) async {
      final url = request.url;
      reads.add(url.path + (url.hasQuery ? '?${url.query}' : ''));
      if (url.path == '/notifications/user/$viewer') return api.json([]);
      if (url.path != path) return api.json([], 403);
      final view = url.queryParameters['view'];
      return api.json([
        for (var i = 0; i < 12; i++)
          {
            'id': 'group-$i',
            'ownerId': viewer,
            'name': 'Alien Fans $i',
            if (view == 'planCounts') 'activePlanCount': i == 11 ? 0 : 1,
            if (view != 'planCounts')
              'members': [
                {
                  'memberId': viewer,
                  'groupId': 'group-$i',
                  'role': 'OWNER',
                  'inviteStatus': 'ACCEPTED',
                  'user': {
                    'username': 'Alex',
                    'profileBadges': [
                      {'badge': 'EARLY_ADOPTER'}
                    ]
                  }
                },
                {
                  'memberId': 'guest',
                  'groupId': 'group-$i',
                  'inviteStatus': 'PENDING'
                }
              ],
            if (view == 'plans')
              'plans': [
                if (i != 11)
                  {...api.plan, 'id': 'plan-$i', 'groupId': 'group-$i'}
              ],
          }
      ]);
    }));
    final social = await const SocialGroupsService().load(viewer);
    expect(social.members.length, 12);
    expect(social.members['group-0']!.first.profileBadges, ['EARLY_ADOPTER']);
    expect(social.members['group-11']!.last.isPending, isTrue);
    const badge = WatchRequestsService();
    final groups = await badge.groups(viewer);
    expect(await badge.activeCount(groups, current: () => true), 11);
    final controller = GroupWatchPlanController();
    addTearDown(controller.dispose);
    final ready = Completer<void>();
    controller.addListener(() {
      if (!controller.loading && !ready.isCompleted) ready.complete();
    });
    controller.bind(userId: viewer);
    await ready.future;
    expect(controller.error, isNull);
    expect(controller.requests.length, 11);
    final last = controller.view(controller.requests.last);
    expect(last.groupName, 'Alien Fans 10');
    expect(last.members.single.profileBadges, ['EARLY_ADOPTER']);
    expect(reads, [
      '$path?view=social',
      '/notifications/user/$viewer?page=true',
      '$path?view=planCounts',
      '$path?view=plans'
    ]);
  });

  test('only a missing route falls back to looking up the legacy group plan',
      () async {
    final api = GroupWatchPlanFixture();
    final reads = <String>[];
    useApiFixture(MockClient((request) async {
      reads.add(request.url.path);
      if (request.url.path.endsWith('/request-destination/patrol-plan')) {
        return api.json({'message': 'No route'}, 404);
      }
      if (request.url.path == path) {
        return api.json([
          {'id': 'fixture-group', 'name': 'Alien Fans', 'ownerId': viewer}
        ]);
      }
      return api.handle(request);
    }));
    expect(
        await GroupService.requestDestination(viewer, 'patrol-plan',
            current: () => true),
        'fixture-group');
    expect(reads, [
      '$path/request-destination/patrol-plan',
      path,
      '/groups/fixture-group/requests'
    ]);
  });
}
