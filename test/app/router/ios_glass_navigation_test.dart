import 'package:flixie_app/app/router/ios_glass_navigation.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'native icon capsule compacts width and height and avoids redundant updates',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    final messenger = tester.binding.defaultBinaryMessenger;
    const availability = MethodChannel('flixie/glass-availability');
    final updates = <MethodCall>[];
    final nativeChannels = <MethodChannel>[];
    messenger.setMockMethodCallHandler(availability, (_) async => true);
    messenger.setMockMethodCallHandler(SystemChannels.platform_views,
        (call) async {
      if (call.method == 'create') {
        final id = (call.arguments as Map)['id'];
        final channel = MethodChannel('flixie/glass-navigation/$id');
        nativeChannels.add(channel);
        messenger.setMockMethodCallHandler(channel, (call) async {
          updates.add(call);
          return null;
        });
      }
      return null;
    });
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      messenger.setMockMethodCallHandler(availability, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      for (final channel in nativeChannels) {
        messenger.setMockMethodCallHandler(channel, null);
      }
    });
    Widget app(bool compact, {bool dark = false}) => MaterialApp(
        theme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
        home: Scaffold(
            bottomNavigationBar: IosGlassNavigation(
                selectedIndex: 0,
                guest: false,
                unread: 2,
                compact: compact,
                onSelected: (_) {},
                fallback: const Text('Fallback'))));
    await tester.pumpWidget(app(false));
    await tester.pumpAndSettle();
    final expanded = tester.getSize(find.byType(UiKitView));
    expect((updates.last.arguments as Map)['dark'], isFalse);
    void expectSecondaryColours(ThemeData theme) {
      final secondary = theme.outlinedButtonTheme.style!;
      final configuration = updates.last.arguments as Map;
      expect(configuration['selectedBackground'],
          secondary.backgroundColor!.resolve({})!.toARGB32());
      expect(configuration['selectedForeground'],
          secondary.foregroundColor!.resolve({})!.toARGB32());
    }

    expectSecondaryColours(AppTheme.lightTheme);
    await tester.pumpWidget(app(false, dark: true));
    await tester.pumpAndSettle();
    expect((updates.last.arguments as Map)['dark'], isTrue);
    expectSecondaryColours(AppTheme.darkTheme);
    await tester.pumpWidget(app(false));
    await tester.pumpAndSettle();
    expect((updates.last.arguments as Map)['dark'], isFalse);
    final initialUpdates = updates.length;
    await tester.pumpWidget(app(false));
    await tester.pumpAndSettle();
    expect(updates.length, initialUpdates);
    await tester.pumpWidget(app(true));
    await tester.pumpAndSettle();
    final compact = tester.getSize(find.byType(UiKitView));
    expect(compact.width, lessThan(expanded.width));
    expect(compact.width / 5, greaterThanOrEqualTo(50));
    expect(compact.height, lessThan(expanded.height));
    expect(compact.height, greaterThanOrEqualTo(44));
    expect((updates.last.arguments as Map)['compact'], isTrue);
    expectSecondaryColours(AppTheme.lightTheme);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('vertical scrolling compacts and restores navigation',
      (tester) async {
    final controller = GlassNavigationScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
        home: NotificationListener<ScrollNotification>(
      onNotification: controller.handleNotification,
      child: ListView.builder(
          itemCount: 100,
          itemBuilder: (_, index) =>
              SizedBox(height: 80, child: Text('$index'))),
    )));
    await tester.drag(find.byType(ListView), const Offset(0, -240));
    await tester.pumpAndSettle();
    expect(controller.value, isTrue);
    await tester.drag(find.byType(ListView), const Offset(0, 80));
    await tester.pumpAndSettle();
    expect(controller.value, isFalse);
  });

  testWidgets('iOS elastic bounce at the bottom keeps the bar compact',
      (tester) async {
    final controller = GlassNavigationScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
        home: NotificationListener<ScrollNotification>(
      onNotification: controller.handleNotification,
      child: ListView(
          physics: const BouncingScrollPhysics(),
          children: const [SizedBox(height: 1200)]),
    )));
    await tester.drag(find.byType(ListView), const Offset(0, -1500));
    await tester.pumpAndSettle();
    expect(controller.value, isTrue);
    await tester.drag(find.byType(ListView), const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(controller.value, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('horizontal carousels do not compact navigation', (tester) async {
    final controller = GlassNavigationScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
        home: NotificationListener<ScrollNotification>(
      onNotification: controller.handleNotification,
      child: ListView(
          scrollDirection: Axis.horizontal,
          children: List.generate(10, (_) => const SizedBox(width: 200))),
    )));
    await tester.drag(find.byType(ListView), const Offset(-240, 0));
    await tester.pumpAndSettle();
    expect(controller.value, isFalse);
  });

  testWidgets('older iOS host safely retains Flutter navigation',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    await tester.pumpWidget(MaterialApp(
        home: IosGlassNavigation(
      selectedIndex: 0,
      guest: false,
      unread: 3,
      onSelected: (_) {},
      fallback: const Text('Original navigation'),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Original navigation'), findsOneWidget);
    expect(tester.takeException(), isNull);
    debugDefaultTargetPlatformOverride = null;
  });
  testWidgets('fallback navigation retains its action on unsupported platforms',
      (tester) async {
    var selected = -1;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
      bottomNavigationBar: IosGlassNavigation(
        selectedIndex: 0,
        guest: true,
        unread: 0,
        onSelected: (value) => selected = value,
        fallback:
            TextButton(onPressed: () => selected = 2, child: const Text('You')),
      ),
    )));
    await tester.tap(find.text('You'));
    expect(selected, 2);
  });
}
