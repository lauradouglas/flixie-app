import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flixie_app/core/auth/foreground_notification_dispatcher.dart';
import 'package:flixie_app/core/auth/notification_deep_link.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/return_reminders/data/return_reminder_service.dart';
import 'package:flixie_app/features/return_reminders/presentation/widgets/return_reminder_setting.dart';

class PreferenceFixture extends ReturnReminderService {
  final loads = <String, Completer<ReturnReminderPreference>>{};
  final saved = <bool>[];
  bool fail = false;
  @override
  Future<ReturnReminderPreference> load(String userId) =>
      loads.putIfAbsent(userId, Completer<ReturnReminderPreference>.new).future;
  @override
  Future<ReturnReminderPreference> save(String id, bool enabled,
      {required bool Function() current}) async {
    if (fail) throw StateError('offline');
    if (!current()) throw StateError('changed');
    saved.add(enabled);
    return ReturnReminderPreference(enabled);
  }
}

void main() {
  test(
      'return pushes are silent while open and route to the intended existing feature',
      () {
    var refreshes = 0, banners = 0;
    const data = {
      'type': 'RETURN_PROMPT',
      'recipientId': 'casey',
      'route': '/profile/diary'
    };
    dispatchForegroundNotification(const RemoteMessage(data: data),
        currentUserId: 'casey',
        currentUri: Uri(path: '/search'),
        refreshWatchPlans: () => refreshes++,
        refreshSocial: () => refreshes++,
        showBanner: (_) => banners++);
    expect(refreshes, 0);
    expect(banners, 0);
    expect(notificationDeepLinkPath(data), '/profile/diary');
  });
  tearDown(() => ApiClient.useClientForTesting(null));
  test(
      'foreground presence is throttled and account switches cancel stale device lookups',
      () async {
    final requests = <Uri>[];
    final device = Completer<ReminderDevice>();
    ApiClient.useClientForTesting(MockClient((r) async {
      requests.add(r.url);
      return http.Response('', 204);
    }));
    var now = DateTime.utc(2026, 11, 4, 12);
    final presence = ReturnReminderPresence(
        service: ReturnReminderService(device: () => device.future),
        now: () => now);
    presence.bind('fictional-casey');
    presence.bind('fictional-robin');
    device.complete(const ReminderDevice('Europe/London', true));
    await Future<void>.delayed(Duration.zero);
    expect(
        requests.map((u) => u.queryParameters['userId']), ['fictional-robin']);
    await presence.resumed();
    expect(requests.length, 1);
    now = now.add(const Duration(minutes: 6));
    await presence.resumed();
    expect(requests.length, 2);
    presence.dispose();
    await presence.resumed();
    expect(requests.length, 2);
  });
  test('opting out needs no native permission and uses an actor-bound request',
      () async {
    http.Request? captured;
    ApiClient.useClientForTesting(MockClient((r) async {
      captured = r;
      return http.Response('{"enabled":false}', 200);
    }));
    final service = ReturnReminderService(
        device: () async => throw StateError('No native plugin'));
    expect(
        (await service.save('fictional-casey', false, current: () => true))
            .enabled,
        false);
    expect(captured!.url.queryParameters['userId'], 'fictional-casey');
    expect(jsonDecode(captured!.body),
        {'enabled': false, 'timezone': 'UTC', 'pushAllowed': false});
  });
  testWidgets(
      'a saved opt-in is explicit and save failures preserve the previous preference',
      (tester) async {
    final service = PreferenceFixture();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: ReturnReminderSetting(
                    userId: 'casey',
                    isCurrentUser: () => true,
                    service: service,
                    showPermissionChoice: false)))));
    expect(find.byType(Switch), findsNothing);
    service.loads['casey']!.complete(const ReturnReminderPreference(false));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, false);
    expect(service.saved, isEmpty);
    service.fail = true;
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, false);
    expect(service.saved, isEmpty);
    service.fail = false;
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(service.saved, [true]);
    expect(tester.widget<Switch>(find.byType(Switch)).value, true);
  });
  testWidgets('late preference loads never leak from the previous account',
      (tester) async {
    final service = PreferenceFixture();
    var owner = 'casey';
    Widget app() => MaterialApp(
        home: Scaffold(
            body: ReturnReminderSetting(
                userId: owner,
                isCurrentUser: () => true,
                service: service,
                showPermissionChoice: false)));
    await tester.pumpWidget(app());
    owner = 'robin';
    await tester.pumpWidget(app());
    service.loads['casey']!.complete(const ReturnReminderPreference(true));
    await tester.pump();
    expect(find.byType(Switch), findsNothing);
    service.loads['robin']!.complete(const ReturnReminderPreference(false));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, false);
  });
  testWidgets(
      'the reminder preference reflows at doubled text on a small phone',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final service = PreferenceFixture();
    await tester.pumpWidget(MaterialApp(
        builder: (c, child) => MediaQuery(
            data: MediaQuery.of(c)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!),
        home: Scaffold(
            body: SingleChildScrollView(
                child: ReturnReminderSetting(
                    userId: 'casey',
                    isCurrentUser: () => true,
                    service: service,
                    showPermissionChoice: false)))));
    service.loads['casey']!.complete(const ReturnReminderPreference(false));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(Switch));
    expect(tester.takeException(), isNull);
  });
}
