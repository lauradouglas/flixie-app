import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/guest/data/first_open_store.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/movies/presentation/pages/advanced_search_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/search_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/guest/guest_router_test.dart'
    show GuestAuth, GuestReferrals;
import '../../features/movies/movie_detail_action_flow_test.dart'
    show ActionAnalytics;

void main() {
  for (final direct in [false, true]) {
    testWidgets(
        'guest real router opens Advanced Search direct=$direct without library hydration',
        (tester) async {
      SharedPreferences.setMockInitialValues(
          {FirstOpenStore.welcomeSeenKey: true});
      GuestAccess.clear();
      addTearDown(GuestAccess.clear);
      final auth = GuestAuth(), analytics = ActionAnalytics();
      final router = buildRouter(auth, analytics, GuestReferrals());
      addTearDown(auth.dispose);
      addTearDown(analytics.dispose);
      addTearDown(router.dispose);
      router.go(direct ? '/search/advanced' : '/search');
      await tester.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
          ],
          child: MaterialApp.router(
              theme: AppTheme.darkTheme, routerConfig: router)));
      await tester.pumpAndSettle();
      if (!direct) {
        await tester.tap(find.text('Advanced'));
        await tester.pumpAndSettle();
      }
      expect(find.byType(AdvancedSearchScreen), findsOneWidget);
      expect(find.text('Who worked together?'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
