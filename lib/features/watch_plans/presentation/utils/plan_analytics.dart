import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import '../../models/unified_watch_plan.dart';

/// Record only acknowledged transitions. Never include plan, member or film IDs.
Future<void> planEvent(
    BuildContext context, UnifiedWatchPlan plan, String event) async {
  try {
    final size = plan.people.length;
    await context.read<AnalyticsController?>()?.logEvent('watch_plan_$event', {
      'source': 'watch_plan',
      'plan_type': plan.solo
          ? 'solo'
          : plan.groupId != null
              ? 'group'
              : 'friend',
      'size_bucket': size == 1
          ? 'one'
          : size == 2
              ? 'two'
              : size <= 5
                  ? 'small'
                  : 'large'
    });
  } catch (_) {
    // Analytics failures must not change the save result.
  }
}
