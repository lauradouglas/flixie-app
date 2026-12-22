import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/movies/presentation/widgets/review_count_label.dart';

void main() {
  testWidgets(
      'scrolling to the Reviews badge starts one read even on repeated visits',
      (tester) async {
    var reads = 0;
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                controller: scroll,
                child: Column(children: [
                  const SizedBox(height: 1200),
                  ReviewCountLabel(count: null, onVisible: () => reads++),
                  const SizedBox(height: 400),
                ])))));
    await tester.pumpAndSettle();
    expect(reads, 0);
    scroll.jumpTo(900);
    await tester.pumpAndSettle();
    expect(reads, 1);
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    scroll.jumpTo(900);
    await tester.pumpAndSettle();
    expect(reads, 1);
  });

  for (final entry in [
    (0, '0'),
    (3, '3'),
    (999, '999'),
    (1000, '1k+'),
    (12345, '1k+')
  ]) {
    testWidgets('review count ${entry.$1} displays ${entry.$2}',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Center(
                  child: SizedBox(
                      width: 80, child: ReviewCountLabel(count: entry.$1))))));
      expect(find.text(entry.$2), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('unknown count has no misleading zero pill', (tester) async {
    await tester
        .pumpWidget(const MaterialApp(home: ReviewCountLabel(count: null)));
    expect(find.text('Reviews'), findsOneWidget);
    expect(find.text('0'), findsNothing);
  });
}
