import 'dart:async';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/features/settings/presentation/widgets/logout_sheet.dart';

void main() {
  for (final (width, scale) in [(320.0, 2.0), (430.0, 1.0), (1024.0, 1.0)]) {
    testWidgets(
        'stay signed in dismisses the responsive logout sheet at $width/$scale',
        (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var calls = 0;
      await tester.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () => showFlixiePromptSheet<void>(
                          context: context,
                          isDismissible: false,
                          builder: (_) => LogoutSheet(onSignOut: () async {
                                calls++;
                              })),
                      child: const Text('Open'))))));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Log out of Flixie?'), findsOneWidget);
      expect(
          find.text(
              'Your films, ratings and lists will be here when you sign back in.'),
          findsOneWidget);
      await tester.ensureVisible(find.text('Stay signed in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Stay signed in'));
      await tester.pumpAndSettle();
      expect(calls, 0);
      expect(find.text('Log out of Flixie?'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final fails in [false, true]) {
    testWidgets('logout stays visible until completion (fails: $fails)',
        (tester) async {
      final pending = Completer<void>();
      var calls = 0;
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (_, __) => Scaffold(
                    body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () => showFlixiePromptSheet<void>(
                            context: context,
                            isDismissible: false,
                            builder: (_) => LogoutSheet(onSignOut: () {
                              calls++;
                              return pending.future;
                            }),
                          ),
                      child: const Text('Open')),
                )))
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
      await tester.pump();
      expect(find.text('Logging you out…'), findsOneWidget);
      expect(find.text('Stay signed in'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Logging you out…'), findsOneWidget);
      expect(calls, 1);
      if (fails) {
        pending.completeError(StateError('offline'));
      } else {
        pending.complete();
      }
      await tester.pumpAndSettle();
      expect(find.text('Logging you out…'), findsNothing);
      expect(find.text('Could not finish logging out. Please try again.'),
          fails ? findsOneWidget : findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
