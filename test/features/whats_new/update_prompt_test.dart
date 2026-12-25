import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/reviews/app_review_idle_gate.dart';
import 'package:flixie_app/core/widgets/startup_projection.dart';
import 'package:flixie_app/features/whats_new/data/whats_new_store.dart';
import 'package:flixie_app/features/whats_new/models/app_update.dart';
import 'package:flixie_app/features/whats_new/presentation/widgets/whats_new_prompt.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../settings_country_test.dart' show CountryAuth, SettingsAnalytics;

class _Auth extends CountryAuth {
  @override
  bool get isAuthenticated => true;
}

class _Consent extends SettingsAnalytics {
  @override
  AnalyticsConsent consent = AnalyticsConsent.unknown;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the release catalogue is newest first with a guide or readable notes',
      () {
    for (final (index, update) in appUpdates.indexed) {
      expect(update.title.trim(), isNotEmpty);
      expect(update.walkthrough != null || update.notes.isNotEmpty, isTrue);
      if (index > 0) {
        expect(update.revision, lessThan(appUpdates[index - 1].revision));
      }
    }
  });

  test('fresh install, ordinary relaunch, list only, new guide and rollback',
      () async {
    final prefs = await SharedPreferences.getInstance();
    const guide = AppUpdate(
        revision: 1, title: 'First', walkthrough: Walkthrough.episodeCatchUp);
    const changes =
        AppUpdate(revision: 2, title: 'Changes', notes: ['A small fix']);
    const latest = AppUpdate(
        revision: 3, title: 'New', walkthrough: Walkthrough.episodeCatchUp);
    WhatsNewStore launch(List<AppUpdate> updates, {bool existing = true}) =>
        WhatsNewStore(prefs, existingInstall: existing, updates: updates);
    expect(launch([guide], existing: false).pending, isNull);
    expect(launch([guide]).pending, isNull);
    expect(launch([changes, guide]).pending, isNull);
    final updated = launch([latest, changes, guide]);
    expect(updated.pending, latest);
    updated.shown(guide);
    expect(updated.pending, latest);
    updated.shown(latest);
    expect(updated.pending, isNull);
    expect(launch([guide]).pending, isNull);
    expect(launch([latest]).pending, isNull);
  });

  testWidgets('upgrade waits for uncovered idle Home and dismisses once',
      (t) async {
    final prefs = await SharedPreferences.getInstance();
    final store = WhatsNewStore(prefs, existingInstall: true);
    final auth = _Auth();
    final consent = _Consent();
    final cover = ValueNotifier(true);
    final router = GoRouter(routes: [
      ShellRoute(
          builder: (context, state, child) => AppReviewIdleGate(
              onIdleBeforeReview: maybeShowWhatsNew, child: child),
          routes: [
            GoRoute(
                path: '/',
                builder: (context, _) => Scaffold(
                    body: TextButton(
                        onPressed: () => showModalBottomSheet<void>(
                            context: context,
                            useRootNavigator: true,
                            useSafeArea: true,
                            builder: (_) => const SizedBox(
                                height: 200, child: Text('Other sheet'))),
                        child: const Text('Open sheet')))),
            GoRoute(
                path: '/other',
                builder: (_, __) => const Scaffold(body: Text('Elsewhere'))),
          ]),
    ]);
    addTearDown(() {
      router.dispose();
      cover.dispose();
      auth.dispose();
      consent.dispose();
    });
    await t.pumpWidget(MultiProvider(
        providers: [
          Provider.value(value: store),
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<AnalyticsController>.value(value: consent),
        ],
        child: MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: router,
            builder: (_, child) => ValueListenableBuilder<bool>(
                valueListenable: cover,
                child: child,
                builder: (_, covering, body) => StartupProjectionScope(
                    covering: covering, child: body!)))));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    Future<void> idle() async {
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
    }

    await idle();
    expect(find.text('What’s new'), findsNothing);
    cover.value = false;
    await idle();
    expect(store.pending, isNotNull);
    await t.tap(find.text('Open sheet'));
    consent.consent = AnalyticsConsent.declined;
    await idle();
    expect(find.text('Other sheet'), findsOneWidget);
    expect(find.text('What’s new'), findsNothing);
    router.pop();
    router.go('/other');
    await idle();
    expect(store.pending, isNotNull);
    router.go('/');
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 3));
    expect(find.text('What’s new'), findsNothing);
    await idle();
    expect(find.text('What’s new'), findsOneWidget);
    expect(find.text('Watch trailer · 15s'), findsOneWidget);
    await t.tap(find.byType(CloseButton));
    await idle();
    expect(find.text('What’s new'), findsNothing);
    expect(WhatsNewStore(prefs, existingInstall: true).pending, isNull);
    await t.pumpWidget(const SizedBox());
  });
}
