import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';
import 'package:flixie_app/features/authentication/presentation/pages/signup_screen.dart';
import 'package:flixie_app/features/authentication/presentation/pages/auth_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../app/router/watch_invite_startup_test.dart' show InviteAuth;
import '../guest/guest_router_test.dart' show GuestReferrals;
import '../movies/movie_detail_action_flow_test.dart' show ActionAnalytics;

void main() {
  for (final theme in [AppTheme.darkTheme, AppTheme.lightTheme]) {
    for (final size in [
      const Size(320, 568),
      const Size(430, 932),
      const Size(844, 390),
      const Size(834, 1194),
      const Size(1194, 834),
    ]) {
      testWidgets(
          'signup logos keep aligned ${theme.brightness.name} lettering at $size',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final auth = InviteAuth();
        final analytics = ActionAnalytics();
        addTearDown(auth.dispose);
        addTearDown(analytics.dispose);
        await tester.pumpWidget(MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<AnalyticsController>.value(
                  value: analytics),
            ],
            child: MaterialApp(
                theme: theme,
                builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: const TextScaler.linear(2)),
                    child: child!),
                home: SignupScreen(referralStore: GuestReferrals()))));
        await tester.pumpAndSettle();

        // The cinema form shows the shared header. AuthScaffold also retains a
        // legacy inline title; render it separately to cover that fallback.
        expect(find.text('Create your account'), findsOneWidget);
        expect(find.byType(StartupWordmark), findsOneWidget);
        final title =
            tester.widget<AuthScaffold>(find.byType(AuthScaffold)).title;
        await tester.pumpWidget(MaterialApp(
            theme: theme, home: Scaffold(body: Center(child: title))));
        await tester.pumpAndSettle();

        final heading = find.byWidgetPredicate((widget) =>
            widget is Text &&
            (widget.textSpan?.toPlainText().startsWith('Join ') ?? false));
        expect(heading, findsOneWidget);
        expect(
            find.descendant(
                of: heading, matching: find.byType(StartupWordmark)),
            findsOneWidget);
        expect(
            find.descendant(
                of: heading,
                matching: find.image(AssetImage(
                    theme.brightness == Brightness.dark
                        ? StartupWordmark.darkAsset
                        : StartupWordmark.lightAsset))),
            findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
