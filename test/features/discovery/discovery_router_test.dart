import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/watchlist/data/guest_watchlist_store.dart';
import 'package:flixie_app/features/discovery/presentation/pages/discovery_screen.dart';
import 'support/discovery_fixture.dart';

void main() {
  testWidgets('iOS updates Explore sections when only route query changes',
      (tester) async {
    final fixture = DiscoveryFixture()..install();
    addTearDown(fixture.dispose);
    fixture.router.go('/explore-flixie');
    await tester.pumpWidget(fixture.app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reasons to return'));
    await tester.pumpAndSettle();
    expect(find.text('Something worth\ncoming back for.'), findsOneWidget);
    fixture.router.go('/explore-flixie?topic=tv');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Mark episode 4 watched'));
    await tester.tap(find.text('Mark episode 4 watched'));
    await tester.pumpAndSettle();
    expect(find.text('Season 1 · Episode 5 is up next'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GuestAccess.clear();
  });
  testWidgets(
      'production router keeps the TV choice on show search after focus is consumed',
      (tester) async {
    final fixture = DiscoveryFixture()..install();
    addTearDown(fixture.dispose);
    fixture.router.go('/start-exploring');
    await tester.pumpWidget(fixture.app());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Keep up with my shows'));
    await tester.tap(find.text('Keep up with my shows'));
    await tester.pumpAndSettle();
    expect(
        tester.widget<TextField>(find.byType(TextField)).decoration?.hintText,
        'Search shows...');
    await tester.enterText(find.byType(TextField), 'Alien');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(
        fixture.requests
            .where((r) => r.url.path == '/search')
            .single
            .url
            .queryParameters['type'],
        'tv');
    // A retained Search tab may have been switched manually since its last entry.
    await tester.tap(find.text('Films'));
    await tester.pumpAndSettle();
    fixture.router.go('/start-exploring');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Keep up with my shows'));
    await tester.tap(find.text('Keep up with my shows'));
    await tester.pumpAndSettle();
    expect(
        tester.widget<TextField>(find.byType(TextField)).decoration?.hintText,
        'Search shows...');
    expect(fixture.router.canPop(), isTrue);
    fixture.router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Your next watch\nstarts here.'), findsOneWidget);
    expect(fixture.requests.every((r) => r.method == 'GET'), isTrue);
    expect(GuestAccess.awaitingAccount, isFalse);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'a successful real guest save offers optional provider education once',
      (tester) async {
    final fixture = DiscoveryFixture()..install();
    addTearDown(fixture.dispose);
    fixture.router.go('/explore-flixie');
    await tester.pumpWidget(fixture.app());
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(DiscoveryScreen));
    final save = GuestAccess.require(context,
        path: '/movies/348', intent: 'watchlist', mediaTitle: 'Alien');
    await tester.pumpAndSettle();
    expect(find.text('Added to your watchlist'), findsOneWidget);
    expect((await GuestWatchlistStore.instance.read()).single.id, 348);
    await tester.ensureVisible(find.text('See where to watch'));
    await tester.tap(find.text('See where to watch'));
    await tester.pumpAndSettle();
    await save;
    expect(find.text('Saved it? See where to watch.'), findsOneWidget);
    expect(GuestAccess.awaitingAccount, isFalse);
    expect(fixture.requests.where((r) => r.method != 'GET'), isEmpty);
    final second = GuestAccess.require(
        tester.element(find.byType(DiscoveryScreen)),
        path: '/movies/157336',
        intent: 'watchlist',
        mediaTitle: 'Interstellar');
    await tester.pumpAndSettle();
    await second;
    expect(find.text('Added to your watchlist'), findsNothing);
    expect(find.text('Interstellar saved to your watchlist'), findsOneWidget);
    expect((await GuestWatchlistStore.instance.read()).length, 2);
    expect(tester.takeException(), isNull);
  });
}
