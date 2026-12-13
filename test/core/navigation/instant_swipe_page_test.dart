import 'package:flixie_app/core/navigation/instant_swipe_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final quick in [false, true]) {
    testWidgets('reduced motion returns immediately, quick $quick',
        (tester) async {
      await tester.pumpWidget(CupertinoApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!),
        home: Builder(
            builder: (context) => CupertinoPageScaffold(
                child: CupertinoButton(
                    onPressed: () {
                      const child = CupertinoPageScaffold(
                          child: Center(child: Text('Detail')));
                      final page = quick
                          ? const InstantSwipePage<void>.quick(child: child)
                          : const InstantSwipePage<void>(child: child);
                      Navigator.of(context).push(page.createRoute(context));
                    },
                    child: const Text('Open')))),
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final context = tester.element(find.text('Detail'));
      expect(ModalRoute.of(context)!.reverseTransitionDuration, Duration.zero);
      Navigator.of(context).pop();
      await tester.pumpAndSettle();
      expect(find.text('Detail'), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });
  }
  Future<void> openPost(WidgetTester tester) async {
    await tester.pumpWidget(CupertinoApp(
      home: Builder(
          builder: (context) => CupertinoPageScaffold(
                child: Center(
                    child: CupertinoButton(
                  onPressed: () => Navigator.of(context)
                      .push<void>(const InstantSwipePage<void>.quick(
                    child: CupertinoPageScaffold(
                      navigationBar:
                          CupertinoNavigationBar(middle: Text('Post')),
                      child: Center(child: Text('Activity content')),
                    ),
                  ).createRoute(context)),
                  child: const Text('Open activity'),
                )),
              )),
    ));
    await tester.tap(find.text('Open activity'));
    await tester.pumpAndSettle();
  }

  testWidgets('back returns to feed within 180 ms', (tester) async {
    await openPost(tester);
    await tester.tap(find.byType(CupertinoNavigationBarBackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 181));
    await tester.pump();
    expect(find.text('Activity content'), findsNothing);
    expect(find.text('Open activity'), findsOneWidget);
  });

  testWidgets('completed edge swipe returns to feed within 180 ms',
      (tester) async {
    await openPost(tester);
    final gesture = await tester.startGesture(const Offset(1, 300));
    await gesture.moveBy(const Offset(500, 0));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 181));
    await tester.pump();
    expect(find.text('Activity content'), findsNothing);
    expect(find.text('Open activity'), findsOneWidget);
  });

  testWidgets('cancelled edge swipe keeps the post and permits back',
      (tester) async {
    await openPost(tester);
    final gesture = await tester.startGesture(const Offset(1, 300));
    await gesture.moveBy(const Offset(100, 0));
    await tester.pump(const Duration(milliseconds: 500));
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 181));
    await tester.pump();
    expect(find.text('Activity content'), findsOneWidget);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    expect(navigator.userGestureInProgress, isFalse);
    await tester.tap(find.byType(CupertinoNavigationBarBackButton));
    await tester.pumpAndSettle();
    expect(find.text('Open activity'), findsOneWidget);
  });
}
