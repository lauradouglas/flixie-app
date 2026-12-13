import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/movies/presentation/pages/search_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'library_readiness_test.dart' show LibraryFixture;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GuestAccess.clear();
  });
  tearDown(GuestAccess.clear);

  for (final coldStart in [true, false]) {
    for (final nativeTabs in [true, false]) {
      testWidgets(
          'signed-in widget cold=$coldStart native=$nativeTabs returns to Search while library loads',
          (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        tester.view.physicalSize = const Size(402, 874);
        tester.view.devicePixelRatio = 1;
        final messenger = tester.binding.defaultBinaryMessenger;
        const availability = MethodChannel('flixie/glass-availability');
        final nativeChannels = <MethodChannel>[];
        messenger.setMockMethodCallHandler(
            availability, (_) async => nativeTabs);
        messenger.setMockMethodCallHandler(SystemChannels.platform_views,
            (call) async {
          if (call.method == 'create') {
            final id = (call.arguments as Map)['id'];
            final channel = MethodChannel('flixie/glass-navigation/$id');
            nativeChannels.add(channel);
            messenger.setMockMethodCallHandler(channel, (_) async => null);
          }
          return null;
        });
        addTearDown(() {
          debugDefaultTargetPlatformOverride = null;
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.binding.platformDispatcher.clearDefaultRouteNameTestValue();
          messenger.setMockMethodCallHandler(availability, null);
          messenger.setMockMethodCallHandler(
              SystemChannels.platform_views, null);
          for (final channel in nativeChannels) {
            messenger.setMockMethodCallHandler(channel, null);
          }
        });

        const widgetUrl = 'flixie:///search?focus=1';
        if (coldStart) {
          // Exercise the native initial route, including unresolved auth,
          // rather than injecting a go() after router construction.
          tester.binding.platformDispatcher.defaultRouteNameTestValue =
              widgetUrl;
        }
        final f = LibraryFixture()..install();
        addTearDown(f.dispose);
        if (coldStart) {
          f.auth.current = AuthStatus.unknown;
        } else {
          f.router.go('/profile');
        }
        await tester.pumpWidget(f.app());
        if (coldStart) {
          await tester.pumpAndSettle();
          expect(f.router.routeInformationProvider.value.uri.path, '/splash');
          f.auth.current = AuthStatus.authenticated;
          f.auth.notifyListeners();
        } else {
          await tester.pump(const Duration(milliseconds: 300));
          f.router.go(widgetUrl);
        }
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(f.router.routeInformationProvider.value.uri.path, '/search');
        expect(find.byType(SearchScreen), findsOneWidget);

        TextField field() => tester.widget<TextField>(find.byType(TextField));
        final textController = field().controller;
        expect(field().focusNode!.hasFocus, isTrue);
        expect(f.auth.dbUser!.hasLibrarySnapshot, isFalse);
        expect(find.text('Loading your library…'), findsNothing);

        Future<void> selectTab(String label, int index) async {
          if (nativeTabs) {
            tester.binding.channelBuffers.push(
                nativeChannels.single.name,
                const StandardMethodCodec()
                    .encodeMethodCall(MethodCall('select', index)),
                (_) {});
          } else {
            await tester.tap(find.byWidgetPredicate((widget) =>
                widget is Semantics && widget.properties.label == label));
          }
          // The pending library placeholder animates on Profile.
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
        }

        // First leave without typing: this reproduced the invalid retained
        // Search location in the TestFlight build's focus cleanup.
        for (var i = 0; i < 2; i++) {
          await selectTab('Profile', 4);
          expect(find.byType(SearchScreen), findsNothing);
          await selectTab('Search', 1);
          expect(find.byType(SearchScreen), findsOneWidget);
          expect(field().controller, same(textController));
          expect(f.router.routeInformationProvider.value.uri.toString(),
              '/search');
        }

        // Search works while the library request remains unresolved.
        await tester.enterText(find.byType(TextField), 'Alien');
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pumpAndSettle();
        expect(find.text('Alien', findRichText: true), findsWidgets);
        expect(f.requests.where((r) => r.url.path == '/search'), hasLength(1));
        await selectTab('Profile', 4);
        await selectTab('Search', 1);
        expect(field().controller, same(textController));
        expect(field().controller!.text, 'Alien');
        expect(find.text('Alien', findRichText: true), findsWidgets);
        expect(f.auth.library.isCompleted, isFalse);

        // Hydration and auth notifications must not invalidate the tab either.
        f.auth.library.complete(f.auth.hydrated());
        await tester.pumpAndSettle();
        await selectTab('Profile', 4);
        f.router.go(widgetUrl);
        await tester.pumpAndSettle();
        expect(field().controller, same(textController));
        expect(field().controller!.selection,
            const TextSelection(baseOffset: 0, extentOffset: 5));
        expect(field().focusNode!.hasFocus, isTrue);
        expect(tester.testTextInput.isVisible, isTrue);
        expect(f.requests.where((r) => r.url.path == '/search'), hasLength(1));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride = null;
      });
    }
  }
}
