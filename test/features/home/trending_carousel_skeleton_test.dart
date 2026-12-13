import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/home/presentation/widgets/trending_carousel_skeleton.dart';
import 'package:flixie_app/core/utils/skeleton.dart';

void main() {
  for (final width in [320.0, 390.0, 1024.0]) {
    for (final description in [false, true]) {
      testWidgets(
          'carousel skeleton reserves artwork and detail space $width/$description',
          (tester) async {
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
                    child: SizedBox(
                        width: width,
                        child: TrendingCarouselSkeleton(
                            showDescription: description))))));
        expect(tester.getSize(find.byType(TrendingCarouselSkeleton)).height,
            width >= 560 ? 386 : (description ? 543 : 475));
        expect(find.byType(SkeletonBox), findsWidgets);
        expect(
            tester.getTopLeft(find.byType(SkeletonBox).first).dx,
            tester.getTopLeft(find.byType(TrendingCarouselSkeleton)).dx +
                (width >= 560 ? 16 : 6 + (width * .90 - 12 - 280 * 2 / 3) / 2));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
