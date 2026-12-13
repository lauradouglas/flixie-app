import 'dart:convert';

import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import 'package:flixie_app/core/widgets/cinema_wordmark.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';
import 'package:flixie_app/features/authentication/presentation/widgets/cinema_auth_scaffold.dart';
import 'package:flixie_app/features/guest/data/first_open_store.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/guest/presentation/guest_home_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/api_fixture.dart';
import '../guest/guest_router_test.dart' show GuestAuth, GuestReferrals;
import '../movies/movie_detail_action_flow_test.dart' show ActionAnalytics;

final _flight = find.byKey(const ValueKey('cinema-wordmark-flight'));

Rect expectLogoFlight(WidgetTester tester) {
  expect(_flight, findsOneWidget);
  final wordmark = tester.widget<FlixieWordmark>(
      find.descendant(of: _flight, matching: find.byType(FlixieWordmark)));
  expect(wordmark.fontSize, inInclusiveRange(24, 30),
      reason: 'Home must never animate the hidden You tab’s 64px logo.');
  expect(
      find.descendant(
          of: _flight,
          matching: find.image(const AssetImage(StartupWordmark.darkAsset))),
      findsOneWidget);
  return tester.getRect(_flight);
}

void expectBetween(Rect flight, Rect home, Rect auth) {
  final bounds = home.expandToInclude(auth).inflate(1);
  expect(bounds.contains(flight.topLeft), isTrue);
  expect(bounds.contains(flight.bottomRight), isTrue);
}

void main() {
  setUpAll(() async {
    for (final family in ['Manrope', '.SF Pro Display', 'Roboto']) {
      await (FontLoader(family)
            ..addFont(
                rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
          .load();
    }
  });
  for (final (device, size) in [
    ('iPad portrait', const Size(834, 1194)),
    ('iPad landscape', const Size(1194, 834)),
    ('iPhone', const Size(390, 844)),
  ]) {
    for (final (action, heading) in [
      ('Sign in', 'Welcome back'),
      ('Join free', 'Create your account'),
    ]) {
      for (final reduced in [false, true]) {
        testWidgets(
            '$device $action moves the visible logo, reduced motion $reduced',
            (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
          try {
            SharedPreferences.setMockInitialValues(
                {FirstOpenStore.welcomeSeenKey: true});
            GuestAccess.clear();
            addTearDown(GuestAccess.clear);
            useApiFixture(MockClient((request) async => http.Response(
                jsonEncode(request.url.path == '/guest/home'
                    ? {'communities': []}
                    : []),
                200)));
            final auth = GuestAuth();
            final analytics = ActionAnalytics();
            final router = buildRouter(auth, analytics, GuestReferrals());
            addTearDown(router.dispose);
            addTearDown(auth.dispose);
            addTearDown(analytics.dispose);
            await tester.pumpWidget(MultiProvider(
              providers: [
                ChangeNotifierProvider<AuthProvider>.value(value: auth),
                ChangeNotifierProvider<AnalyticsController>.value(
                    value: analytics),
              ],
              child: MaterialApp.router(
                  routerConfig: router,
                  theme:
                      AppTheme.darkTheme.copyWith(platform: TargetPlatform.iOS),
                  builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(context)
                          .copyWith(disableAnimations: reduced),
                      child: child!)),
            ));
            await tester.pumpAndSettle();

            // Visit You first so its large logo remains in the retained shell.
            // It must not become a Hero destination while Home is selected.
            router.go('/profile');
            await tester.pumpAndSettle();
            router.go('/');
            await tester.pumpAndSettle();
            final homeBounds = tester.getRect(find.byType(CinemaWordmark));
            await tester.tap(find.text(action).first);
            await tester.pump();
            final entrance = <Rect>[];
            if (!reduced) {
              for (var frame = 0; frame < 4; frame++) {
                await tester.pump(const Duration(milliseconds: 50));
                entrance.add(expectLogoFlight(tester));
              }
            } else {
              expect(_flight, findsNothing);
            }
            await tester.pumpAndSettle();
            expect(find.text(heading), findsOneWidget);
            final authBounds = tester.getRect(find.byType(CinemaWordmark));
            for (final rect in entrance) {
              expectBetween(rect, homeBounds, authBounds);
            }
            if (!reduced) {
              expect(
                  (entrance.first.center - homeBounds.center).distance,
                  lessThan(
                      (entrance.last.center - homeBounds.center).distance));
            }

            if (!reduced && device == 'iPad portrait' && action == 'Sign in') {
              await tester.enterText(
                  find.byType(TextFormField).first, 'AlienFan');
              tester.testTextInput.hide();
              final swipe = await tester.startGesture(const Offset(5, 250));
              await swipe.moveBy(const Offset(110, 0));
              await tester.pump();
              await swipe.moveBy(const Offset(100, 0));
              await tester.pump(const Duration(milliseconds: 16));
              // Interactive swipes keep each logo attached to its page, as
              // before; cancelling must restore the header and form draft.
              expect(_flight, findsNothing);
              await swipe.moveBy(const Offset(-200, 0));
              await tester.pump();
              await swipe.up();
              await tester.pumpAndSettle();
              expect(find.text('AlienFan'), findsOneWidget);
              expect(find.text(heading), findsOneWidget);
              expect(_flight, findsNothing);
              expect(tester.getRect(find.byType(CinemaWordmark)), authBounds);
            }

            await tester.tap(find.byTooltip('Back'));
            await tester.pump();
            if (!reduced) {
              final returning = <Rect>[];
              for (var frame = 0; frame < 4; frame++) {
                await tester.pump(const Duration(milliseconds: 50));
                final rect = expectLogoFlight(tester);
                expectBetween(rect, homeBounds, authBounds);
                returning.add(rect);
              }
              expect(
                  (returning.last.center - homeBounds.center).distance,
                  lessThan(
                      (returning.first.center - homeBounds.center).distance));
            } else {
              expect(_flight, findsNothing);
            }
            await tester.pumpAndSettle();
            expect(tester.getRect(find.byType(CinemaWordmark)), homeBounds);
            expect(_flight, findsNothing);
            expect(find.byType(GuestHomeScreen), findsOneWidget);
            expect(find.byType(CinemaAuthScaffold), findsNothing);
            expect(router.routeInformationProvider.value.uri.path, '/');
            expect(tester.takeException(), isNull);
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            debugDefaultTargetPlatformOverride = null;
          }
        });
      }
    }
  }
}
