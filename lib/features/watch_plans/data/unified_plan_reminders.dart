import 'package:flixie_app/core/auth/push_notification_service.dart';
import '../models/unified_watch_plan.dart';

bool unifiedPlanNeedsReminders(UnifiedWatchPlan p, String viewer) =>
    !p.closed &&
    !p.complete &&
    !p.allDeclined &&
    p.selectedMovieId != null &&
    p.sharedWatch == null &&
    p.missedReporter(viewer) == null &&
    p.confirmed &&
    p.schedule != null &&
    p.confirmedFor.contains(viewer) &&
    p.person(viewer)?.going == true &&
    p.person(viewer)?.logged == false &&
    p.person(viewer)?.missed == false;

/// Reconcile only after all active pages have succeeded. An absent plan
/// on a partial read is not evidence that a reminder should be cancelled.
Future<void> reconcileUnifiedReminders(
  List<UnifiedWatchPlan> rows,
  String viewer,
  bool Function() current, {
  Future<Set<String>> Function(String) pending =
      PushNotificationService.pendingUnifiedPlans,
  Future<void> Function(String, {String scope}) cancel =
      PushNotificationService.cancelWatchPlanReminders,
  Future<void> Function(UnifiedWatchPlan, String) schedule =
      syncUnifiedPlanReminders,
}) async {
  final eligible = {
    for (final p in rows)
      if (unifiedPlanNeedsReminders(p, viewer)) p.id: p
  };
  final previous = await pending(viewer);
  for (final id in previous.difference(eligible.keys.toSet())) {
    if (!current()) return;
    await cancel(id, scope: 'UNIFIED');
  }
  for (final plan in eligible.values) {
    if (!current()) return;
    await schedule(plan, viewer);
  }
}

Future<void> syncUnifiedPlanReminders(UnifiedWatchPlan p, String viewer) async {
  if (!unifiedPlanNeedsReminders(p, viewer)) {
    await PushNotificationService.cancelWatchPlanReminders(p.id,
        scope: 'UNIFIED');
    return;
  }
  await PushNotificationService.scheduleWatchPlanReminders(
      planId: p.id,
      scheduledFor: p.schedule!.at,
      dateOnly: p.schedule!.dateOnly,
      title: p.title,
      withName: p.solo ? 'your own plan' : p.company(viewer),
      deepLink: '/plans/${p.id}',
      scope: 'UNIFIED');
}
