import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/core/auth/foreground_watch_plan_notice.dart';
import 'package:flixie_app/core/auth/notification_deep_link.dart';
import 'package:flixie_app/core/utils/notification_destination.dart';
import 'package:flixie_app/features/close_friends/presentation/pages/close_friend_activity_page.dart';
import 'package:flixie_app/features/profile/presentation/controllers/notification_inbox_controller.dart';
import 'package:flixie_app/features/profile/presentation/notification_inbox_actions.dart';
import 'package:flixie_app/features/profile/presentation/widgets/notification_inbox/notification_inbox_view.dart';
import 'package:flixie_app/features/profile/presentation/widgets/notification_inbox_card.dart';
import 'package:flixie_app/models/notification.dart';
import 'recommendations_journey.dart';
import '../saved_for_us/saved_for_us_journey.dart' show PairFixture;

Map<String, dynamic> payload(String event) => {
      'type': 'CLOSE_FRIEND_ACTIVITY',
      'event': event,
      'actorId': 'j',
      'recipientId': 'viewer',
      'notificationId': 'notice',
      'route': '/notifications',
      'itemId': 'two',
      if (event.startsWith('RECAP_')) 'year': '2026',
    };

FlixieNotification notice(Map<String, dynamic> data) =>
    FlixieNotification.fromJson({
      'id': 'notice',
      'type': data['type'],
      'action': 'RECEIVED',
      'read': true,
      'closed': false,
      'userId': 'viewer',
      'message': data['hasRecommendation'] == 'true'
          ? 'Priya wants to be your Close Friend and sent you a recommendation.'
          : 'Priya wants to be Close Friends with you.',
      'notificationReceived': '2026-12-30T10:00:00Z',
      'data': data,
    });

void main() {
  test('inbox polling keeps confirmations and repeat recommendations quiet',
      () {
    for (final event in [
      'WATCHLIST_RECOMMENDED',
      'CLOSE_FRIEND_ACCEPTED',
      'CLOSE_FRIEND_DECLINED',
      'WATCHLIST_RECOMMENDATION_ACCEPTED',
      'WATCHLIST_RECOMMENDATION_DECLINED',
      'WATCH_CONFIRMED',
      'SAVE_ACCEPTED',
      'RECAP_APPROVED'
    ]) {
      expect(
          ForegroundWatchPlanNotice.fromPayload(
              {...payload(event), 'delivery': 'inbox'},
              currentUserId: 'viewer', body: 'From a friend'),
          isNull);
    }
  });
  testWidgets(
      'shared-save notification opens the right friend and the requested title first',
      (t) async {
    final f = PairFixture()
      ..outgoing = {
        'id': 'two',
        'mine': false,
        'title': PairFixture.show,
        'note': 'Another night?'
      };
    final data = {...payload('SAVE_TOGETHER'), 'actorId': 's'};
    await f.launch(t, notification: Uri.parse(notificationDeepLinkPath(data)));
    expect(find.text('You & Sophie'), findsOneWidget);
    expect(find.text('“Another night?”'), findsOneWidget);
    expect(t.getTopLeft(find.text('“Another night?”')).dy,
        lessThan(t.getTopLeft(find.text('“Friday at mine?”')).dy));
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('a stale shared-save push cannot fall back to another collection',
      (t) async {
    final f = PairFixture();
    await f.launch(t,
        notification:
            Uri.parse(notificationDeepLinkPath(payload('SAVE_TOGETHER'))));
    expect(find.text('You & Sophie'), findsNothing);
    expect(find.text('Return to Notifications'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  test('pushes and inbox cards agree, only unresolved actions stay when read',
      () {
    for (final entry in {
      'SAVE_TOGETHER': 'together',
      'CONFIRM_WATCH': 'together',
      'RECAP_REVIEW': 'recap',
      'WATCHLIST_RECOMMENDED': 'recommendations',
    }.entries) {
      final data = payload(entry.key);
      final item = notice(data);
      expect(notificationBelongsInInbox(item), true);
      expect(notificationDestination(item), notificationDeepLinkPath(data));
      final target = Uri.parse(notificationDestination(item));
      expect(target.path, '/notifications/close-friends/${entry.value}');
      expect(target.queryParameters['item'], 'two');
      expect(target.queryParameters['friend'], 'j');
      if (entry.value == 'recap') {
        expect(target.queryParameters['year'], '2026');
      }
      expect(
          ForegroundWatchPlanNotice.fromPayload(data,
              currentUserId: 'other', body: 'Alert'),
          isNull);
      expect(
          ForegroundWatchPlanNotice.fromPayload(data,
                  currentUserId: 'viewer', body: 'Alert')
              ?.path,
          target.toString());
    }
    for (final event in [
      'CLOSE_FRIEND_ACCEPTED',
      'CLOSE_FRIEND_DECLINED',
      'WATCHLIST_RECOMMENDATION_ACCEPTED',
      'WATCHLIST_RECOMMENDATION_DECLINED',
      'SAVE_ACCEPTED',
      'WATCH_CONFIRMED',
      'RECAP_APPROVED'
    ]) {
      expect(notificationBelongsInInbox(notice(payload(event))), false);
    }
    expect(
        notificationDeepLinkPath(
            {...payload('SAVE_TOGETHER'), 'actorId': '../bad'}),
        '/notifications');
  });

  test('acceptance and decline cards take the sender to the right friend', () {
    for (final event in [
      'CLOSE_FRIEND_ACCEPTED',
      'CLOSE_FRIEND_DECLINED',
      'WATCHLIST_RECOMMENDATION_ACCEPTED',
      'WATCHLIST_RECOMMENDATION_DECLINED'
    ]) {
      final data = payload(event);
      expect(notificationDestination(notice(data)), '/friends/j');
      expect(notificationNeedsResponse(notice(data)), false);
    }
  });

  for (final attached in [false, true]) {
    for (final accept in [true, false]) {
      testWidgets(
          'read Close Friends request can be ${accept ? 'accepted' : 'declined'} from Notifications (attached pick: $attached)',
          (t) async {
        final fixture = SuggestionsFixture()
          ..incoming = true
          ..withPick = attached;
        final n = notice({
          'type': 'CLOSE_FRIEND_REQUEST',
          'actorId': 'p',
          'closeFriendRequestId': 'invite',
          if (attached) 'hasRecommendation': 'true'
        });
        expect(notificationNeedsResponse(n), true);
        final inbox = NotificationInboxController(onCache: (_, __) {})
          ..bind('viewer', [n]);
        addTearDown(inbox.dispose);
        await fixture.open(t,
            page: Scaffold(
                body: ListenableBuilder(
                    listenable: inbox,
                    builder: (context, _) => NotificationInboxView(
                        notifications: inbox.notifications,
                        processingIds: inbox.processingIds,
                        loading: false,
                        error: null,
                        onRetry: () {},
                        onMarkAllRead: () {},
                        onDismiss: (_) {},
                        onOptions: (_) {},
                        onRespond: (n, action) => respondToInboxNotification(
                            context, inbox, n, action),
                        onOpen: (_, __) => fail(
                            'Close Friends invitations use their own decision buttons')))));
        expect(
            find.textContaining('Watchlist matching starts'), findsOneWidget);
        expect(find.textContaining('will be notified'), findsOneWidget);
        if (attached) {
          expect(
              find.textContaining('sent you a recommendation'), findsOneWidget);
        }
        expect(find.text('Alien'), findsNothing);
        await press(t, accept ? 'Accept' : 'Decline');
        expect(fixture.responses, [accept ? 'accept' : 'decline']);
        expect(fixture.members.contains('p'), accept);
        expect(inbox.notifications, isEmpty);
        expect(fixture.decisions, isEmpty);
        if (attached && accept) {
          expect(find.text('Alien'), findsOneWidget);
          expect(find.textContaining('first horror night'), findsOneWidget);
          await press(t, 'Decline');
          expect(fixture.decisions, {'attached': 'decline'});
          expect(fixture.members, contains('p'));
          expect(fixture.auth.current.movieWatchlist, isEmpty);
        } else {
          expect(find.text('Alien'), findsNothing);
        }
        await t.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets(
      'notification puts the requested film before newer recommendations',
      (t) async {
    final fixture = SuggestionsFixture();
    await fixture.open(t,
        page: CloseFriendActivityPage(
            uri: Uri.parse(
                notificationDeepLinkPath(payload('WATCHLIST_RECOMMENDED')))));
    expect(find.text('Alien'), findsOneWidget);
    await press(t, 'Decline');
    expect(fixture.decisions, {'two': 'decline'});
    await t.pumpWidget(const SizedBox());
  });
}
