import 'package:flixie_app/core/navigation/tab_refresh_controller.dart';
import 'package:flixie_app/models/group.dart';
import 'package:flixie_app/models/group_member.dart';
import 'package:flixie_app/models/group_watch_request.dart';

/// The header can render before its full plan read finishes. Newly mounted
/// tabs can join that read, but retries and later refreshes always fetch anew.
class GroupDetailSnapshot {
  GroupDetailSnapshot({
    required this.viewer,
    required this.group,
    required this.members,
    required this.plans,
  });

  final String viewer;
  final Group group;
  final List<GroupMember> members;
  final Future<List<GroupWatchRequest>?> plans;
  final _age = Stopwatch()..start();
  final _socialRevision = TabRefreshController.social.value;
  final _planRevision = TabRefreshController.watchPlans.value;

  bool matches(String groupId, String userId) =>
      group.id == groupId &&
      viewer == userId &&
      _socialRevision == TabRefreshController.social.value &&
      _planRevision == TabRefreshController.watchPlans.value &&
      _age.elapsed < const Duration(seconds: 30);
}
