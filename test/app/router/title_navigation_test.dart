import 'package:flixie_app/app/router/flixie_tablet_navigation.dart';
import 'package:flixie_app/app/router/ios_glass_navigation.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../support/watchlist_auth.dart';

void main() {
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    for (final type in ['movies', 'shows']) {
      testWidgets(
          '$platform $type detail retains back and destination navigation',
          (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(() {
          debugDefaultTargetPlatformOverride = null;
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        final auth = TestAuth();
        final router = GoRouter(routes: [
          GoRoute(
              path: '/',
              builder: (context, _) => Scaffold(
                  body: TextButton(
                      onPressed: () => context.push('/$type/1'),
                      child: const Text('Open title')))),
          GoRoute(
              path: '/search',
              builder: (_, __) => const Scaffold(body: Text('Discover'))),
          GoRoute(
              path: '/$type/:id',
              builder: (context, _) => FlixieTabletRouteFrame(
                  titleNavigation: true,
                  child: Scaffold(
                      appBar: AppBar(title: const Text('Title detail')),
                      body: ListView(children: const [
                        SizedBox(height: 1000),
                        Text('Last section')
                      ])))),
        ]);
        addTearDown(router.dispose);
        addTearDown(auth.dispose);
        await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
            value: auth, child: MaterialApp.router(routerConfig: router)));
        await tester.tap(find.text('Open title'));
        await tester.pumpAndSettle();
        expect(find.text('Title detail'), findsOneWidget);
        expect(find.byType(IosGlassNavigation),
            platform == TargetPlatform.iOS ? findsOneWidget : findsNothing);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(find.text('Open title'), findsOneWidget);
        if (platform == TargetPlatform.iOS) {
          await tester.tap(find.text('Open title'));
          await tester.pumpAndSettle();
          IosGlassNavigation navigation() => tester
              .widget<IosGlassNavigation>(find.byType(IosGlassNavigation));
          expect(navigation().compact, isFalse);
          final frameScaffold = tester.widget<Scaffold>(find
              .ancestor(
                of: find.byType(ValueListenableBuilder<bool>),
                matching: find.byType(Scaffold),
              )
              .first);
          expect(frameScaffold.extendBody, isTrue);
          await tester.drag(find.byType(ListView), const Offset(0, -240));
          await tester.pumpAndSettle();
          expect(navigation().compact, isTrue);
          await tester.drag(find.byType(ListView), const Offset(0, 100));
          await tester.pumpAndSettle();
          expect(navigation().compact, isFalse);
          expect(navigation().selectedIndex, -1);
          navigation().onSelected(1);
          await tester.pumpAndSettle();
          expect(find.text('Discover'), findsOneWidget);
          expect(find.text('Title detail'), findsNothing);
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride = null;
      });
    }
  }
}
