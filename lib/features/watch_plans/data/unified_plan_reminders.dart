import 'package:flixie_app/core/auth/push_notification_service.dart';
import '../models/unified_watch_plan.dart';

bool unifiedPlanNeedsReminders(UnifiedWatchPlan p, String viewer) =>
    !p.closed &&
    !p.complete &&
    p.sharedWatch == null &&
    p.missedReporter(viewer) == null &&
    p.confirmed &&
    p.schedule != null &&
    p.confirmedFor.contains(viewer) &&
    p.person(viewer)?.going == true &&
    p.person(viewer)?.logged == false &&
    p.person(viewer)?.missed == false;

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
