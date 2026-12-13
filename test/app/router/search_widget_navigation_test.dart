import 'dart:convert';

import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/guest/data/first_open_store.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/movies/presentation/pages/search_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/guest/guest_router_test.dart'
    show GuestAuth, GuestReferrals;
import '../../features/movies/movie_detail_action_flow_test.dart'
    show ActionAnalytics;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(
        {FirstOpenStore.welcomeSeenKey: true});
    GuestAccess.clear();
  });
  tearDown(() {
    ApiClient.useClientForTesting(null);
    GuestAccess.clear();
    debugDefaultTargetPlatformOverride = null;
  });

  for (final (coldStart, mode) in [
    (true, null),
    (false, null),
    (true, 'shows'),
    (false, 'shows'),
  ]) {
    testWidgets(
        'widget launch cold=$coldStart mode=$mode can leave empty Search and reopen its tab',
        (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final searches = <http.Request>[];
      ApiClient.useClientForTesting(MockClient((request) async {
        final Object data;
        if (request.url.path == '/search') {
          searches.add(request);
          data = {'page': 1, 'totalPages': 1, 'totalResults': 0, 'results': []};
        } else if (request.url.path == '/guest/home') {
          data = {'activity': [], 'communities': []};
        } else {
          data = [];
        }
        return http.Response(jsonEncode(data), 200,
            headers: {'content-type': 'application/json'});
      }));
      final auth = GuestAuth();
      final analytics = ActionAnalytics();
      final router = buildRouter(auth, analytics, GuestReferrals());
      addTearDown(router.dispose);
      addTearDown(auth.dispose);
      addTearDown(analytics.dispose);
      final widgetUrl =
          'flixie:///search?focus=1${mode == null ? '' : '&mode=$mode'}';
      final searchLocation = '/search${mode == null ? '' : '?mode=$mode'}';
      if (coldStart) router.go(widgetUrl);
      await tester.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
          ],
          child: MaterialApp.router(
              theme: AppTheme.darkTheme, routerConfig: router)));
      await tester.pumpAndSettle();
      if (!coldStart) {
        router.go(widgetUrl);
        await tester.pumpAndSettle();
      }
      Finder tab(String label) => find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.label == label);
      TextField field() => tester.widget<TextField>(find.byType(TextField));
      expect(field().focusNode!.hasFocus, isTrue);
      expect(field().controller!.text, isEmpty);
      final textController = field().controller;

      // Do not submit or type anything before leaving the widget destination.
      for (final destination in ['You', 'Home', 'You']) {
        await tester.tap(tab(destination));
        await tester.pumpAndSettle();
        expect(find.byType(SearchScreen), findsNothing);
        await tester.tap(tab('Search'));
        await tester.pumpAndSettle();
        expect(find.byType(SearchScreen), findsOneWidget);
        expect(router.routeInformationProvider.value.uri.toString(),
            searchLocation);
        expect(field().controller, same(textController));
        expect(tester.takeException(), isNull);
      }
      expect(searches, isEmpty);
      await tester.enterText(find.byType(TextField), 'Alien');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(searches, hasLength(1));
      expect(searches.single.url.queryParameters['value'], 'Alien');
      expect(searches.single.url.queryParameters['type'],
          mode == 'shows' ? 'tv' : 'all');

      // Repeated widget launches still focus/select the retained query after
      // navigating away, without fetching it again or changing the mode.
      await tester.tap(tab('You'));
      await tester.pumpAndSettle();
      router.go(widgetUrl);
      await tester.pumpAndSettle();
      expect(field().controller, same(textController));
      expect(field().controller!.text, 'Alien');
      expect(field().controller!.selection,
          const TextSelection(baseOffset: 0, extentOffset: 5));
      expect(field().focusNode!.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      expect(
          router.routeInformationProvider.value.uri.toString(), searchLocation);
      expect(searches, hasLength(1));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
