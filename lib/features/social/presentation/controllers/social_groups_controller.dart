import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/models/group.dart';
import 'package:flixie_app/models/group_member.dart';
import 'package:flixie_app/models/notification.dart';
import '../../data/social_groups_service.dart';

class SocialGroupsController extends ChangeNotifier {
  SocialGroupsController(
      {required this.auth, this.service = const SocialGroupsService()})
      : viewer = auth.dbUser?.id {
    groups = List.of(auth.cachedGroups ?? []);
    loading = groups.isEmpty && viewer != null;
  }
  final AuthProvider auth;
  final SocialGroupsService service;
  final String? viewer;
  List<Group> groups = [];
  Map<String, GroupMember> pendingInvites = {};
  Map<String, List<GroupMember>> groupMembers = {};
  Map<String, FlixieNotification> inviteNotifications = {};
  Map<String, int> memberCounts = {};
  Map<String, String> _inviters = {};
  String? inviterFor(String? id) =>
      _inviters[id] ?? inviteNotifications[id]?.senderName;
  bool loading = false;
  String? error;
  int _generation = 0;
  bool _disposed = false;
  bool get owns => !_disposed && auth.dbUser?.id == viewer;
  Future<void> load() async {
    if (!owns || viewer == null) return;
    final generation = ++_generation;
    bool current() => owns && generation == _generation;
    try {
      final result = await service.load(viewer!, owns: current);
      if (!current()) return;
      groups = result.groups;
      pendingInvites = result.pending;
      groupMembers = result.members;
      inviteNotifications = result.notifications;
      _inviters = Map.of(result.inviters);
      memberCounts = {
        for (final group in result.confirmed)
          if (group.id case final id?)
            id: group.memberCount ??
                groupMembers[id]?.where((m) => m.isAccepted).length ??
                0,
      };
      error = null;
      _cacheConfirmed();
    } catch (_) {
      if (current()) error = groups.isEmpty ? 'Failed to load groups.' : null;
    } finally {
      if (current()) {
        loading = false;
        notifyListeners();
      }
    }
  }

  void addCreated(Group group) {
    if (!owns) return;
    _generation++;
    groups = [...groups, group];
    loading = false;
    _cacheConfirmed();
    notifyListeners();
  }

  void resolveInvite(String id, {required bool accepted}) {
    if (!owns) return;
    _generation++;
    pendingInvites.remove(id);
    inviteNotifications.remove(id);
    _inviters.remove(id);
    if (!accepted) groups.removeWhere((g) => g.id == id);
    loading = false;
    _cacheConfirmed();
    notifyListeners();
  }

  void _cacheConfirmed() {
    auth.updateCachedGroups(
        groups.where((g) => !pendingInvites.containsKey(g.id)).toList());
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
