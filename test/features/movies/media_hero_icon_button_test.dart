import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/movies/presentation/widgets/media_hero_icon_button.dart';

void main() {
  testWidgets('header controls retain accessible back and share actions',
      (tester) async {
    var back = 0, share = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Row(children: [
      MediaHeroIconButton(
          icon: Icons.arrow_back, label: 'Back', onPressed: () => back++),
      MediaHeroIconButton(
          icon: Icons.ios_share_rounded,
          label: 'Share',
          color: const Color(0xFF5599FF),
          onPressed: () => share++),
    ]))));
    await tester.tap(find.byTooltip('Back'));
    await tester.tap(find.byTooltip('Share'));
    expect(back, 1);
    expect(share, 1);
    for (final control in find.byType(MediaHeroIconButton).evaluate()) {
      expect(tester.getSize(find.byWidget(control.widget)).shortestSide,
          greaterThanOrEqualTo(44));
    }
    expect(tester.takeException(), isNull);
  });
}
