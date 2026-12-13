import 'package:flixie_app/core/auth/firebase_environment.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flixie_app/core/auth/push_notification_service.dart';
import 'package:flixie_app/core/navigation/current_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

GoRouter makeRouter(GlobalKey<NavigatorState> key) => GoRouter(
      navigatorKey: key,
      routes: [
        GoRoute(
            path: '/', builder: (_, __) => const Scaffold(body: Text('Home'))),
        GoRoute(
            path: '/notifications',
            builder: (_, __) => const Scaffold(body: Text('Inbox'))),
        GoRoute(
            path: '/watchlist',
            builder: (_, __) => const Scaffold(body: Text('Saved films'))),
      ],
    );

void main() {
  testWidgets(
      'a cold check-in is recipient-bound and a duplicate tap keeps the open editor',
      (tester) async {
    final key = GlobalKey<NavigatorState>(), router = makeRouter(key);
    addTearDown(() {
      PushNotificationService.detachRouter(router);
      router.dispose();
    });
    const path = '/watchlist?checkIn=log';
    Map<String, dynamic> payload(String owner) =>
        {'type': 'RETURN_PROMPT', 'route': path, 'recipientId': owner};
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    PushNotificationService.attachRouter(router);
    PushNotificationService.handleNotificationTap(payload('another'),
        coldStart: true);
    await expectLater(
        PushNotificationService.initialize(
            userId: 'fixture-return',
            databaseUserId: 'viewer',
            navigatorKey: key),
        FirebaseEnvironment.useEmulators
            ? completes
            : throwsA(isA<FirebaseException>()));
    await tester.pumpAndSettle();
    expect(currentRouterUri(router).path, '/');
    PushNotificationService.handleNotificationTap(payload('viewer'));
    await tester.pumpAndSettle();
    expect(currentRouterUri(router).toString(), path);
    showModalBottomSheet<void>(
        context: tester.element(find.text('Saved films')),
        useRootNavigator: true,
        useSafeArea: true,
        builder: (_) => const Text('Watch draft'));
    await tester.pumpAndSettle();
    PushNotificationService.handleNotificationTap(payload('viewer'));
    await tester.pumpAndSettle();
    expect(find.text('Watch draft'), findsOneWidget);
    PushNotificationService.handleNotificationTap({...payload('viewer'), 'checkInDay': '2027-01-06'});
    await tester.pumpAndSettle();
    expect(find.text('Watch draft'), findsNothing);
    expect(currentRouterUri(router).queryParameters['day'], '2027-01-06');
  });
  testWidgets('disposing an old root preserves the replacement router',
      (tester) async {
    final old = makeRouter(GlobalKey<NavigatorState>());
    final key = GlobalKey<NavigatorState>();
    final replacement = makeRouter(key);
    addTearDown(() {
      PushNotificationService.detachRouter(replacement);
      old.dispose();
      replacement.dispose();
    });
    await tester.pumpWidget(MaterialApp.router(routerConfig: replacement));
    await expectLater(
        PushNotificationService.initialize(
            userId: 'fixture-router-replacement',
            databaseUserId: 'viewer',
            navigatorKey: key),
        FirebaseEnvironment.useEmulators
            ? completes
            : throwsA(isA<FirebaseException>()));
    PushNotificationService.attachRouter(old);
    PushNotificationService.attachRouter(replacement);
    PushNotificationService.detachRouter(old);
    PushNotificationService.handleNotificationTap({'route': '/notifications'});
    await tester.pumpAndSettle();
    expect(currentRouterUri(replacement).path, '/notifications');
    expect(find.text('Inbox'), findsOneWidget);
  });

  testWidgets('detaching the active root stops navigation into it',
      (tester) async {
    final key = GlobalKey<NavigatorState>();
    final router = makeRouter(key);
    addTearDown(() {
      PushNotificationService.detachRouter(router);
      router.dispose();
    });
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await expectLater(
        PushNotificationService.initialize(
            userId: 'fixture-router-retired',
            databaseUserId: 'viewer',
            navigatorKey: key),
        FirebaseEnvironment.useEmulators
            ? completes
            : throwsA(isA<FirebaseException>()));
    PushNotificationService.attachRouter(router);
    PushNotificationService.detachRouter(router);
    PushNotificationService.handleNotificationTap({'route': '/notifications'});
    await tester.pumpAndSettle();
    expect(currentRouterUri(router).path, '/');
    expect(find.text('Home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
