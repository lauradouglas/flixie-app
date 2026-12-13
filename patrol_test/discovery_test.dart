import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/discovery/presentation/widgets/first_open_examples.dart';
import '../test/features/discovery/support/discovery_fixture.dart';

void main() {
  for (final (region, textScale) in [('GB', 1.0), ('GB', 1.5), ('US', 1.0)]) {
    patrolTest(
        'first opening explains benefits and lets a guest browse in $region at $textScale text',
        ($) async {
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      GuestAccess.clear();
      final fixture = DiscoveryFixture()..install();
      final captureKey = GlobalKey();
      final capturePrefix =
          '${region == 'US' ? 'us-' : ''}${textScale == 1 ? '' : 'large-text-'}';
      await $.pumpWidgetAndSettle(RepaintBoundary(
          key: captureKey,
          child:
              fixture.app(textScale: textScale, locale: Locale('en', region))));
      final tester = $.tester;
      expect(find.text('What shall\nwe watch?'), findsOneWidget);
      expect(fixture.requests, isEmpty);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
      for (var page = 1; page <= 4; page++) {
        await captureDiscovery(
            tester, captureKey, '${capturePrefix}benefit-$page');
        if (page == 1) {
          await tester.tap(find.text('Just me'));
          await tester.tap(find.text('Try another mood'));
          await tester.pumpAndSettle();
          expect(find.text('A pick for you'), findsOneWidget);
          expect(find.text('Past Lives'), findsOneWidget);
          await tester.tap(find.text('With friends'));
          await tester.tap(find.text('Try another mood'));
          await tester.pumpAndSettle();
          expect(find.text('Hoppers'), findsOneWidget);
        }
        if (page == 2) {
          await tester.tap(find.text('TV shows'));
          await tester.pumpAndSettle();
          expect(find.text('Severance'), findsOneWidget);
          await captureDiscovery(
              tester, captureKey, '${capturePrefix}benefit-watchlist-shows');
          await tester.tap(find.text('Films'));
          await tester.pumpAndSettle();
        }
        if (page == 3) {
          expect(find.text('Your picks.\nGetting smarter.'), findsOneWidget);
          expect(
              find.text(region == 'US'
                  ? 'Try rating, recommending or favoriting.'
                  : 'Try rating, recommending or favouriting.'),
              findsOneWidget);
          final rating =
              find.byKey(const ValueKey('first-open-example-rating'));
          await tester.ensureVisible(rating);
          await tester.tap(rating);
          await tester.pumpAndSettle();
          expect(find.text('A drama pick for your taste.'), findsOneWidget);
          await tester
              .tap(find.byKey(const ValueKey('first-open-example-favourite')));
          await tester.pumpAndSettle();
          expect(
              find.text('For your love of intimate dramas.'), findsOneWidget);
          final recommendation =
              find.byKey(const ValueKey('first-open-example-recommendation'));
          await tester.ensureVisible(recommendation);
          await tester.tap(recommendation);
          await tester.pumpAndSettle();
          expect(find.text('Recommending a film helps shape your taste.'),
              findsOneWidget);
          expect(
              find.text('For your love of thoughtful dramas.'), findsOneWidget);
          expect(fixture.requests, isEmpty);
          await captureDiscovery(
              tester, captureKey, '${capturePrefix}benefit-personal-pick');
        }
        if (page < 4) {
          await tester.tap(find.byTooltip('Next'));
          await tester.pumpAndSettle();
        }
      }
      expect(find.text('Find your\nfilm people.'), findsOneWidget);
      expect(find.text('Comfort watches'), findsOneWidget);
      expect(fixture.requests, isEmpty);
      await tester.tap(find.text('Keep exploring'));
      await tester.pumpAndSettle();
      expect(fixture.router.routeInformationProvider.value.uri.path, '/');
      expect(GuestAccess.awaitingAccount, isFalse);
      expect(fixture.requests.every((r) => r.method == 'GET'), isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      fixture.dispose();
    }, tags: ['discovery']);
  }

  patrolTest(
      'optional discovery opens real TV search and keeps examples isolated',
      ($) async {
    // Fictional, in-memory preferences and a GET-only loopback-free API fixture.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    GuestAccess.clear();
    final fixture = DiscoveryFixture()..install();
    fixture.router.go('/start-exploring');
    final captureKey = GlobalKey();
    await $.pumpWidgetAndSettle(
        RepaintBoundary(key: captureKey, child: fixture.app()));
    final tester = $.tester;
    Future<void> capture(String name) =>
        captureDiscovery(tester, captureKey, name);

    await capture('first-visit');
    await tester.ensureVisible(find.text('Keep up with my shows'));
    await tester.tap(find.text('Keep up with my shows'));
    await tester.pumpAndSettle();
    expect(
        tester.widget<TextField>(find.byType(TextField)).decoration?.hintText,
        'Search shows...');
    await $(find.byType(TextField)).enterText('Alien');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(
        fixture.requests
            .where((r) => r.url.path == '/search')
            .last
            .url
            .queryParameters['type'],
        'tv');
    fixture.router.go('/start-exploring');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('More ways to enjoy Flixie'));
    await tester.tap(find.text('More ways to enjoy Flixie'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Have a little fun'));
    await tester.tap(find.text('Have a little fun'));
    await tester.pumpAndSettle();
    expect(find.text('A little cinema intermission'), findsOneWidget);
    fixture.router.go('/explore-flixie');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reasons to return'));
    await tester.pumpAndSettle();
    expect(find.text('Something worth\ncoming back for.'), findsOneWidget);
    await capture('reasons-to-return');
    fixture.router.go('/explore-flixie?topic=tv');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Mark episode 4 watched'));
    await tester.tap(find.text('Mark episode 4 watched'));
    await tester.pumpAndSettle();
    expect(find.text('Season 1 · Episode 5 is up next'), findsOneWidget);
    await capture('tv-example');
    expect(fixture.requests.every((r) => r.method == 'GET'), isTrue);
    expect(GuestAccess.awaitingAccount, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    fixture.dispose();
  }, tags: ['discovery']);
}

Future<void> captureDiscovery(
    WidgetTester tester, GlobalKey captureKey, String name) async {
  for (final asset in [
    ...firstOpenPosterAssets,
    'assets/icon/community_pips/pip-flixie-hoodie.png',
    'assets/icon/community_pips/pip-detective.png',
    'assets/icon/pip_emote_thumbs_up.png',
    'assets/images/why-flixie-alien.jpg',
    'assets/images/guest-favourites/interstellar.jpg',
    'assets/images/guest-watch-plan-jurassic-park.jpg'
  ]) {
    await precacheImage(AssetImage(asset), captureKey.currentContext!);
  }
  await tester.pumpAndSettle();
  final boundary =
      captureKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 2);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final directory =
      Directory('${Directory.systemTemp.path}/flixie-discovery-proof');
  await directory.create(recursive: true);
  await File('${directory.path}/$name.png')
      .writeAsBytes(bytes!.buffer.asUint8List());
  image.dispose();
}
