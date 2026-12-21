import 'package:collection/collection.dart';
import 'package:flixie_app/models/notification.dart';

/// A sender, invitation or schedule can change without the notification ID,
/// read flag or timestamp changing. Preserve those updates too.
bool sameNotificationPage(
    List<FlixieNotification>? previous, List<FlixieNotification> current) {
  if (previous == null || previous.length != current.length) return false;
  const deep = DeepCollectionEquality();
  for (var i = 0; i < previous.length; i++) {
    final a = previous[i], b = current[i];
    if (identical(a, b)) continue;
    if (a.id != b.id ||
        a.userId != b.userId ||
        a.read != b.read ||
        a.updatedAt != b.updatedAt ||
        a.type != b.type ||
        a.action != b.action ||
        a.event != b.event ||
        a.message != b.message ||
        a.title != b.title ||
        a.closed != b.closed ||
        a.relatedId != b.relatedId ||
        a.linkId != b.linkId ||
        a.notificationReceived != b.notificationReceived ||
        a.createdAt != b.createdAt ||
        !deep.equals(a.senderUser, b.senderUser) ||
        !deep.equals(a.link, b.link) ||
        !deep.equals(a.data, b.data)) {
      return false;
    }
  }
  return true;
}

List<FlixieNotification> visibleNotificationsForUser(
  Iterable<FlixieNotification> notifications,
  String userId,
) {
  final byDeduplicationKey = <String, FlixieNotification>{};
  final visible = <FlixieNotification>[];

  for (final notification in notifications.where((n) => n.userId == userId)) {
    final key = _scheduleKey(notification) ?? _watchLifecycleKey(notification);
    if (key == null) {
      visible.add(notification);
      continue;
    }
    final existing = byDeduplicationKey[key];
    if (existing == null ||
        _sortDate(notification).isAfter(_sortDate(existing))) {
      byDeduplicationKey[key] = notification;
    }
  }

  visible.addAll(byDeduplicationKey.values);
  visible.sort((a, b) => _sortDate(b).compareTo(_sortDate(a)));
  return visible;
}

int visibleUnreadNotificationCount(
  Iterable<FlixieNotification> notifications,
  String userId,
) =>
    visibleNotificationsForUser(notifications, userId)
        .where((notification) => !notification.isRead)
        .length;

String? _watchLifecycleKey(FlixieNotification notification) {
  final event = notification.watchPlanEvent;
  if (notification.isWatchPlanNotification && event != null) {
    final requestId = notification.linkedRequestId;
    if (requestId == null || requestId.isEmpty) return null;
    final proposalId = notification.data?['scheduleProposalId']?.toString() ??
        notification.data?['proposedFor']?.toString();
    return 'WATCH_PLAN:$requestId:$event:${proposalId ?? ''}';
  }
  if (notification.type == FlixieNotification.groupRequest &&
      notification.action == FlixieNotification.actionSent) {
    final requestId = notification.linkedRequestId;
    if (requestId == null || requestId.isEmpty) return null;
    return '${notification.type}:$requestId:${notification.action}';
  }
  if (notification.type != FlixieNotification.movieWatchRequest &&
      notification.type != FlixieNotification.showWatchRequest) {
    return null;
  }
  if (notification.action != FlixieNotification.actionAccepted &&
      notification.action != FlixieNotification.actionDeclined) {
    return null;
  }
  final requestId = notification.linkedRequestId;
  if (requestId == null || requestId.isEmpty) return null;
  return '${notification.type}:$requestId:${notification.action}';
}

String? _scheduleKey(FlixieNotification notification) {
  if (notification.watchPlanEvent != null) return null;
  if (notification.type != FlixieNotification.movieWatchRequest &&
      notification.type != FlixieNotification.showWatchRequest) {
    return null;
  }
  final requestId = notification.linkedRequestId;
  if (requestId == null || requestId.isEmpty) return null;
  final status = notification.watchRequestScheduleStatus?.toUpperCase();
  if (status != 'PROPOSED' && status != 'AGREED' && status != 'DECLINED') {
    return null;
  }
  final proposal = notification.latestWatchScheduleProposal;
  final proposalId = proposal?['id']?.toString();
  final proposedFor = proposal?['proposedFor']?.toString();
  return [
    notification.type,
    requestId,
    status,
    if (proposalId?.isNotEmpty == true)
      proposalId
    else if (proposedFor?.isNotEmpty == true)
      proposedFor,
  ].join(':');
}

DateTime _sortDate(FlixieNotification notification) =>
    DateTime.tryParse(notification.receivedAt) ??
    DateTime.fromMillisecondsSinceEpoch(0);
