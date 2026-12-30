import 'package:flixie_app/core/utils/watch_plan_schedule.dart';
import 'package:flixie_app/models/group_watch_request.dart';
import 'package:flixie_app/models/watch_request.dart';
import 'unified_watch_plan.dart';

WatchPlanPreview? unifiedPlanPreview(UnifiedWatchPlan plan, String viewer) {
  if (plan.closed ||
      plan.complete ||
      plan.person(viewer)?.response == 'declined') {
    return null;
  }
  final schedule = plan.displaySchedule;
  return WatchPlanPreview(
      id: 'unified:${plan.id}',
      title: plan.title,
      company: plan.company(viewer),
      route: '/plans/${plan.id}',
      needsReply: plan.needsReply(viewer),
      finishedForViewer: plan.isPastFor(viewer),
      people: plan.people
          .where((p) => p.response != 'declined')
          .map((p) => p.user)
          .toList(),
      posterPath: plan.show?.poster ??
          plan.film?.poster ??
          plan.films.firstOrNull?.poster,
      actualWatch: plan.sharedWatch,
      scheduledFor: plan.sharedWatch == null ? schedule?.at : null,
      dateOnly: schedule?.dateOnly ?? false);
}

class WatchPlanPreview {
  const WatchPlanPreview(
      {required this.id,
      required this.title,
      required this.company,
      required this.route,
      required this.needsReply,
      this.finishedForViewer = false,
      this.people = const [],
      this.posterPath,
      this.actualWatch,
      this.scheduledFor,
      this.dateOnly = false});
  final String id, title, company, route;
  final bool needsReply, dateOnly;
  final bool finishedForViewer;
  final DateTime? scheduledFor;
  final List<WatchRequestUser> people;
  final String? posterPath;
  final PlanActualWatch? actualWatch;

  bool upcoming(DateTime now) =>
      scheduledFor != null &&
      !watchPlanScheduleHasPassed(scheduledFor!, dateOnly: dateOnly, now: now);
}

WatchPlanPreview? directPlanPreview(
    WatchRequest plan, String viewer, DateTime now) {
  if (!plan.isWatchRequest ||
      plan.isTerminal ||
      (plan.requesterId != viewer &&
          plan.recipientId != viewer &&
          plan.participantFor(viewer) == null) ||
      plan.participantFor(viewer)?.response.toUpperCase() == 'DECLINED') {
    return null;
  }
  // The API returns confirmations newest first. Preserve that fallback for
  // older records without timestamps, and otherwise use the first watch log.
  WatchConfirmation? firstWatch;
  for (final log in plan.watchConfirmations.reversed.where((c) => c.watched)) {
    final at = DateTime.tryParse(log.createdAt ?? '');
    final firstAt = DateTime.tryParse(firstWatch?.createdAt ?? '');
    if (firstWatch == null ||
        (at != null && firstAt != null && at.isBefore(firstAt))) {
      firstWatch = log;
    }
  }
  final actual = firstWatch == null
      ? null
      : PlanActualWatch(
          userId: firstWatch.userId,
          watchedAt: DateTime.tryParse(firstWatch.watchedAt ?? ''));
  final companions = plan.viewingPeople
      .where((person) => person.id != viewer)
      .map((person) => person.displayName)
      .where((name) => name.trim().isNotEmpty)
      .join(', ');
  return WatchPlanPreview(
      id: 'direct:${plan.id}',
      title: plan.watchPlanTitle,
      company: companions.isNotEmpty
          ? companions
          : plan.otherUser(viewer)?.displayName ?? 'your friend',
      route: '/watch-requests/${Uri.encodeComponent(plan.id)}',
      needsReply:
          plan.planStageFor(viewer, now: now) == WatchPlanStage.needsReply,
      finishedForViewer: plan.hasCurrentUserConfirmed(viewer),
      people: plan.viewingPeople,
      posterPath: plan.movie?.posterPath ??
          plan.candidates
              .where((c) => c.id == plan.selectedCandidateId)
              .firstOrNull
              ?.posterPath,
      actualWatch: actual,
      scheduledFor: actual == null ? plan.scheduledFor : null,
      dateOnly: plan.scheduledDateOnly);
}

WatchPlanPreview? groupPlanPreview(GroupWatchRequest plan, String groupId,
    String groupName, String viewer, DateTime now) {
  final member =
      plan.memberStatuses.where((m) => m.memberId == viewer).firstOrNull;
  final expiry = DateTime.tryParse(plan.expiresAt ?? '');
  if (!plan.isActive ||
      (expiry != null && now.isAfter(expiry)) ||
      plan.currentUserResponse == WatchResponseDecision.declined ||
      member?.status == 'DECLINED') {
    return null;
  }
  final accepted = plan.userId == viewer ||
      plan.hasCurrentUserAccepted == true ||
      plan.currentUserResponse == WatchResponseDecision.accepted ||
      member?.status == 'ACCEPTED';
  final proposal = plan.activeScheduleProposal;
  final reviewSchedule = proposal != null &&
      proposal.proposerId != viewer &&
      !const {'ACCEPTED', 'DECLINED'}
          .contains(proposal.responseFor(viewer)?.status.toUpperCase());
  final id = plan.databaseRequestId ?? plan.id;
  final people = <String, WatchRequestUser>{
    if (plan.requesterUsername != null)
      plan.userId: WatchRequestUser(
          id: plan.userId,
          username: plan.requesterUsername!,
          avatar: plan.requesterAvatar,
          profileBadges: plan.requesterProfileBadges),
    for (final member in plan.memberStatuses
        .where((m) => m.username != null && m.status != 'DECLINED'))
      member.memberId: WatchRequestUser(
          id: member.memberId,
          username: member.username!,
          avatar: member.avatar,
          profileBadges: member.profileBadges),
  };
  return WatchPlanPreview(
      id: 'group:$id',
      title: plan.movieTitle?.trim().isNotEmpty == true
          ? plan.movieTitle!
          : 'Choose a film',
      company: groupName,
      people: people.values.toList(),
      posterPath: plan.moviePosterPath,
      route: Uri(
          path: '/groups/$groupId',
          queryParameters: {'tab': 'requests', 'requestId': id}).toString(),
      needsReply: !accepted || reviewSchedule,
      finishedForViewer: plan.hasCurrentUserCompleted == true ||
          plan.hasLoggedFor(viewer) ||
          plan.hasMissedFor(viewer) ||
          member?.watchEntryId != null ||
          member?.rating != null,
      scheduledFor: DateTime.tryParse(plan.scheduledFor ?? ''),
      dateOnly: plan.scheduledDateOnly);
}

List<WatchPlanPreview> sortPlanPreviews(
    Iterable<WatchPlanPreview> plans, DateTime now) {
  final result = plans.toList();
  result.sort((a, b) {
    final aUpcoming = a.upcoming(now), bUpcoming = b.upcoming(now);
    if (aUpcoming != bUpcoming) return aUpcoming ? -1 : 1;
    if (aUpcoming) {
      final order = a.scheduledFor!.compareTo(b.scheduledFor!);
      if (order != 0) return order;
    }
    if (a.needsReply != b.needsReply) return a.needsReply ? -1 : 1;
    return a.id.compareTo(b.id);
  });
  return result;
}
