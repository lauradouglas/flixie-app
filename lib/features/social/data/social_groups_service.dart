import 'package:flixie_app/core/api/collection_pages.dart';
import 'package:flixie_app/models/group.dart';
import 'package:flixie_app/models/group_member.dart';
import 'package:flixie_app/models/notification.dart';
import 'package:flixie_app/features/profile/data/notification_service.dart';
import 'group_service.dart';

class SocialGroupsSnapshot {
  const SocialGroupsSnapshot(
      {required this.confirmed,
      required this.groups,
      required this.pending,
      required this.members,
      required this.notifications,
      this.inviters = const {}});

  factory SocialGroupsSnapshot.fromCards(
      Map<String, dynamic> data, String viewer) {
    final confirmed = <Group>[];
    final previews = <String, List<GroupMember>>{};
    for (final card in (data['groups'] as List).cast<Map<String, dynamic>>()) {
      final group = Group.fromJson(card);
      confirmed.add(group);
      // Keep the five-avatar preview separate from full rosters used by chat
      // and Watch Plans. An empty preview never triggers a membership read.
      previews[group.id!] = (card['memberPreview'] as List)
          .cast<Map<String, dynamic>>()
          .map(GroupMember.fromJson)
          .toList(growable: false);
    }
    final groups = [...confirmed];
    final pending = <String, GroupMember>{};
    final inviters = <String, String>{};
    for (final invite
        in (data['invites'] as List).cast<Map<String, dynamic>>()) {
      final group = Group.fromJson(invite);
      final id = group.id!;
      if (previews.containsKey(id) || pending.containsKey(id)) continue;
      groups.add(group);
      pending[id] = GroupMember(
          groupId: id,
          memberId: viewer,
          role: 'MEMBER',
          inviteStatus: 'PENDING');
      if (invite['invitedByUsername'] case final String name) {
        inviters[id] = name;
      }
    }
    // The invitation transaction also closes the linked notification.
    return SocialGroupsSnapshot(
        confirmed: confirmed,
        groups: groups,
        pending: pending,
        members: previews,
        inviters: inviters,
        notifications: {});
  }
  final List<Group> confirmed, groups;
  final Map<String, GroupMember> pending;
  final Map<String, List<GroupMember>> members;
  final Map<String, FlixieNotification> notifications;
  final Map<String, String> inviters;
}

/// One viewer-scoped read for group cards and pending invitations.
class SocialGroupsService {
  const SocialGroupsService();
  Future<Object?> readGroups(String viewer) => getCollection(
      '/groups/user/$viewer',
      queryParams: {'view': 'social'},
      pageSize: 100,
      fields: const ['groups', 'invites'],
      count: (page) =>
          (page['groups'] as List).length + (page['invites'] as List).length);
  Future<List<FlixieNotification>> notifications(String viewer) =>
      NotificationService.getNotifications(viewer);
  Future<List<GroupMember>> members(String group) =>
      GroupService.getGroupMembers(group);
  Future<SocialGroupsSnapshot> load(String viewer,
      {bool Function()? owns}) async {
    final data = await readGroups(viewer);
    if (data is Map<String, dynamic>) {
      return SocialGroupsSnapshot.fromCards(data, viewer);
    }

    // Older servers ignore the view and return the normal list. Reuse it
    // and request the inbox only on this path.
    final confirmed = (data as List)
        .cast<Map<String, dynamic>>()
        .map(Group.fromJson)
        .toList();
    final notices = (owns?.call() ?? true)
        ? await notifications(viewer).catchError((_) => <FlixieNotification>[])
        : <FlixieNotification>[];
    final invites = <String, FlixieNotification>{};
    final extra = <Group>[];
    for (final notice in notices) {
      final id = notice.groupInviteGroupId;
      if (notice.type != FlixieNotification.groupInvite ||
          id == null ||
          notice.action == FlixieNotification.actionAccepted ||
          notice.action == FlixieNotification.actionDeclined) {
        continue;
      }
      invites[id] = notice;
      if (!confirmed.any((g) => g.id == id) && !extra.any((g) => g.id == id)) {
        extra.add(Group(
            id: id,
            name: notice.groupInviteGroupName ?? 'Invited Group',
            ownerId: ''));
      }
    }
    final pending = <String, GroupMember>{
      for (final g in extra)
        g.id!: GroupMember(
            groupId: g.id!,
            memberId: viewer,
            role: 'MEMBER',
            inviteStatus: 'PENDING')
    };
    final memberMap = <String, List<GroupMember>>{};
    final queue = confirmed.where((g) => g.id != null).iterator;
    Future<void> worker() async {
      while ((owns?.call() ?? true) && queue.moveNext()) {
        final group = queue.current;
        final rows = group.members ??
            await members(group.id!).catchError((_) => <GroupMember>[]);
        if (!(owns?.call() ?? true)) return;
        memberMap[group.id!] = rows;
        for (final row in rows) {
          if (row.memberId == viewer && row.isPending) pending[group.id!] = row;
        }
      }
    }

    await Future.wait(List.generate(4, (_) => worker()));
    return SocialGroupsSnapshot(
        confirmed: confirmed,
        groups: [...confirmed, ...extra],
        pending: pending,
        members: memberMap,
        notifications: invites);
  }
}
