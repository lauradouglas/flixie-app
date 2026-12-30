import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_friends_section.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/home_watch_plans_carousel.dart';
import 'support/startup_handoff_fixture.dart';

void main() {
  testWidgets(
      'Home anchors New plan beside friends and opens existing composer',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final f = StartupHandoffFixture();
    await f.install();
    try {
      await t.pumpWidget(Provider<MovieService>(
          create: (_) => MovieService(), child: f.app(reduced: true)));
      f.resolveSession();
      f.releaseLibrary();
      f.releaseTrending();
      f.releasePlans();
      for (var i = 0; i < 25; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      final heading = find.byType(HomeWatchPlansHeading);
      expect(heading, findsOneWidget);
      expect(find.text('Make a Watch Plan'), findsNothing);
      expect(
          t.getTopLeft(heading).dy,
          greaterThanOrEqualTo(
              t.getTopLeft(find.byType(HomeFriendsSection)).dy));
      final create = find.text('New plan');
      await t.ensureVisible(create);
      await t.pumpAndSettle();
      await t.tap(create);
      await t.pumpAndSettle();
      final sheet = find.byType(BottomSheet);
      expect(sheet, findsOneWidget);
      Navigator.of(t.element(sheet)).pop();
      await t.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(f.requests.where((r) => r.method != 'GET'), isEmpty);
      expect(t.takeException(), isNull);
    } finally {
      await t.pumpWidget(const SizedBox());
      await f.dispose();
    }
  });
}
