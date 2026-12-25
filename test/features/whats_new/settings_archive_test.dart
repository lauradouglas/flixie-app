import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/app/theme/appearance_controller.dart';
import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/settings/presentation/pages/settings_screen.dart';
import 'package:flixie_app/features/settings/presentation/pages/help_support_screen.dart';
import 'package:flixie_app/features/whats_new/data/whats_new_store.dart';
import 'package:flixie_app/features/whats_new/models/app_update.dart';
import 'package:flixie_app/features/whats_new/presentation/pages/whats_new_screen.dart';
import 'package:flixie_app/features/guides/presentation/widgets/episode_walkthrough.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../settings_country_test.dart' show CountryAuth, SettingsAnalytics;
import '../../support/api_fixture.dart';

class _DecidedAnalytics extends SettingsAnalytics {
  @override
  AnalyticsConsent get consent => AnalyticsConsent.declined;
}

void main() {
  testWidgets(
      'Settings opens the archive and can replay a previously dismissed guide',
      (t) async {
    useApiFixture(MockClient((_) async => http.Response('[]', 200)));
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = WhatsNewStore(prefs, existingInstall: true)
      ..shown(appUpdates.first);
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __) => const SettingsScreen()),
      GoRoute(path: '/whats-new', builder: (_, __) => const WhatsNewScreen()),
      GoRoute(
          path: '/help-support', builder: (_, __) => const HelpSupportScreen()),
    ]);
    addTearDown(router.dispose);
    await t.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AppearanceController>(
              create: (_) => AppearanceController(prefs)),
          ChangeNotifierProvider<AuthProvider>(create: (_) => CountryAuth()),
          ChangeNotifierProvider<AnalyticsController>(
              create: (_) => _DecidedAnalytics()),
          Provider.value(value: store),
        ],
        child: MaterialApp.router(
            theme: AppTheme.darkTheme, routerConfig: router)));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('What’s new'), 400,
        scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('What’s new'));
    await t.pumpAndSettle();
    expect(find.text('Other improvements'), findsNothing);
    for (final _ in appUpdates.first.highlights) {
      await t.tap(find.byTooltip('Next highlight'));
      await t.pumpAndSettle();
    }
    expect(find.text('Other improvements'), findsOneWidget);
    expect(find.textContaining('Home loads your next episode'), findsOneWidget);
    expect(find.textContaining('Interviews & extras'), findsOneWidget);
    expect(find.textContaining('Watch Plan'), findsOneWidget);
    expect(find.textContaining('six step-by-step guides'), findsOneWidget);
    for (final _ in appUpdates.first.highlights) {
      await t.tap(find.byTooltip('Previous highlight'));
      await t.pumpAndSettle();
    }
    expect(find.text('Other improvements'), findsNothing);
    expect(find.textContaining('last episode you finished', findRichText: true),
        findsOneWidget);
    expect(find.byType(EpisodeWalkthrough), findsNothing);
    for (final label in ['Watch trailer · 15s', 'Try it yourself']) {
      await t.ensureVisible(find.text(label));
      await t.pumpAndSettle();
      await t.tap(find.text(label));
      await t.pumpAndSettle();
      expect(find.byType(EpisodeWalkthrough), findsOneWidget);
      expect(find.text('Open Episodes'), findsOneWidget);
      await t.tap(find.byType(CloseButton));
      await t.pumpAndSettle();
      expect(find.byType(WhatsNewScreen), findsOneWidget);
    }
    router.pop();
    await t.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    await t.ensureVisible(find.text('Help Center'));
    await t.pumpAndSettle();
    await t.tap(find.text('Help Center'));
    await t.pumpAndSettle();
    expect(find.byType(HelpSupportScreen), findsOneWidget);
    for (final guide in Walkthrough.values) {
      expect(find.byKey(ValueKey(guide)), findsOneWidget);
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a notes-only release stays readable above earlier walkthroughs',
      (t) async {
    await t.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: WhatsNewScreen(updates: [
          const AppUpdate(
              revision: 2,
              title: 'Small fixes',
              notes: ['A list change', 'A second fix']),
          appUpdates.first,
        ])));
    expect(find.text('Small fixes'), findsOneWidget);
    expect(find.text('A second fix'), findsOneWidget);
    expect(find.text('Earlier updates'), findsOneWidget);
    expect(find.text('Watch trailer · 15s'), findsOneWidget);
    expect(find.byType(EpisodeWalkthrough), findsNothing);
  });
}
