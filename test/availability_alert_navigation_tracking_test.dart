import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/auth/firebase_environment.dart';
import 'package:flixie_app/core/auth/push_notification_service.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'core/analytics/acquisition_attribution_test.dart' show Backend, Consent;

void main() {
  for (final coldStart in [false, true]) {
    testWidgets(
        'episode bell opens its show on a ${coldStart ? 'cold' : 'warm'} tap',
        (tester) async {
      final key = GlobalKey<NavigatorState>();
      final router = GoRouter(navigatorKey: key, routes: [
        GoRoute(
            path: '/', builder: (_, __) => const Scaffold(body: Text('Home'))),
        GoRoute(
            path: '/shows/:id',
            builder: (_, state) => Scaffold(
                body: Text(
                    'Show ${state.pathParameters['id']} from ${state.uri.queryParameters['source']}'))),
      ]);
      addTearDown(() {
        PushNotificationService.detachRouter(router);
        router.dispose();
      });
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      PushNotificationService.attachRouter(router);
      void tap() => PushNotificationService.handleNotificationTap({
            'recipientId': 'fixture-casey',
            'type': 'AVAILABILITY_ALERT',
            'event': 'NEW_EPISODE_RELEASE',
            'episodeReminder': 'true',
            'mediaType': 'tv',
            'mediaId': '224377',
            'route': '/shows/224377?source=notification',
          }, coldStart: coldStart);
      if (coldStart) tap();
      await expectLater(
          PushNotificationService.initialize(
              userId: 'fixture-episode-$coldStart',
              databaseUserId: 'fixture-casey',
              navigatorKey: key),
          FirebaseEnvironment.useEmulators
              ? completes
              : throwsA(isA<FirebaseException>()));
      if (!coldStart) tap();
      await tester.pumpAndSettle();
      expect(find.text('Show 224377 from notification'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final grouped in [false, true]) {
      testWidgets(
          '${coldStart ? 'cold' : 'warm'} ${grouped ? 'grouped' : 'single'} alert tracks once and retains navigation',
          (tester) async {
        SharedPreferences.setMockInitialValues({});
        final backend = Backend();
        final analytics = AnalyticsController(
            backend: backend, consentStore: Consent(AnalyticsConsent.accepted));
        await tester.runAsync(() => analytics.initialize());
        await tester.runAsync(() async {
          analytics.bindAvailabilityAccount('fixture-ellie');
        });
        final key = GlobalKey<NavigatorState>();
        final destination =
            grouped ? '/notifications' : '/movies/348?source=notification';
        final router = GoRouter(navigatorKey: key, routes: [
          GoRoute(
              path: '/',
              builder: (_, __) => const Scaffold(body: Text('Home'))),
          GoRoute(
              path: '/notifications',
              builder: (_, __) => const Scaffold(body: Text('Inbox'))),
          GoRoute(
              path: '/movies/348',
              builder: (_, __) => const Scaffold(body: Text('Alien'))),
        ]);
        addTearDown(() {
          PushNotificationService.detachRouter(router);
          router.dispose();
          analytics.dispose();
        });
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await expectLater(
            PushNotificationService.initialize(
                userId: 'fixture-${coldStart}_$grouped',
                databaseUserId: 'fixture-ellie',
                navigatorKey: key),
            FirebaseEnvironment.useEmulators
                ? completes
                : throwsA(isA<FirebaseException>()));
        PushNotificationService.attachRouter(router, analytics: analytics);
        final payload = <String, dynamic>{
          'type': 'AVAILABILITY_ALERT',
          'recipientId': 'fixture-ellie',
          'route': destination,
          'event': grouped ? 'WATCHLIST_DIGEST' : 'SUBSCRIPTION_AVAILABLE',
          if (grouped) 'attributionTokens': '["token-1","token-2"]',
          if (!grouped) ...{
            'notificationId': 'fixture-alien',
            'mediaType': 'movie',
            'mediaId': '348'
          },
        };
        await tester.runAsync(() async {
          PushNotificationService.handleNotificationTap(payload,
              coldStart: coldStart);
          PushNotificationService.handleNotificationTap(payload,
              coldStart: coldStart);
          await Future<void>.delayed(const Duration(milliseconds: 30));
        });
        await tester.pumpAndSettle();
        expect(find.text(grouped ? 'Inbox' : 'Alien'), findsOneWidget);
        expect(
            backend.events
                .where((e) => e.name == 'availability_alert_opened')
                .length,
            1);
        if (grouped) {
          await tester.runAsync(() => analytics.availabilityAlertOpened({
                'type': 'AVAILABILITY_ALERT',
                'recipientId': 'fixture-ellie',
                'event': 'SUBSCRIPTION_AVAILABLE',
                'notificationId': 'fixture-inbox-alien',
                'attributionToken': 'token-1',
                'mediaType': 'movie',
                'mediaId': '348',
              }, surface: 'inbox'));
        }
        await tester.runAsync(
            () => analytics.watchLogged(contentType: 'movie', contentId: 348));
        final conversions = backend.events
            .where((e) => e.name == 'availability_alert_watch_logged');
        expect(conversions.length, 1);
        expect(conversions.single.properties,
            containsPair('alert_scope', grouped ? 'grouped' : 'single'));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
