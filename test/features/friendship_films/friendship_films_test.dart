import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/friendship_films/presentation/pages/friendship_films_page.dart';
import 'package:flixie_app/features/friendship_films/presentation/widgets/film_recap.dart';
import '../close_friends/recommendations_journey.dart' show press;
import 'friendship_films_journey.dart';

void screen(WidgetTester t, Size size) {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  addTearDown(t.view.reset);
}

const page = FriendshipFilmsPage(owner: 'viewer', initialFriend: 's');
void main() {
  setUpAll(() async {
    WidgetController.hitTestWarningShouldBeFatal = true;
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
  });
  testWidgets(
      'Close Friends to movie nights, taste, safe shows, annual approval and first confirmation',
      (t) async {
    screen(t, const Size(390, 844));
    await friendshipJourney(t);
  });
  testWidgets('Recipient reviews only selected details, approves and withdraws',
      (t) async {
    screen(t, const Size(320, 568));
    final data = FilmsFixture()
      ..mine = false
      ..status = 'pending'
      ..fields = ['taste', 'posters'];
    await data.open(t, page: page, light: true, scale: 1.55);
    await press(t, 'Review your 2026 recap');
    expect(find.text('Laura & Sophie'), findsNothing);
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('Share recap'), findsNothing);
    await press(t, 'Approve this version');
    await press(t, 'Share recap');
    expect(find.text('Copy image'), findsOneWidget);
    expect(find.text('Save image'), findsOneWidget);
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    await press(t, 'Withdraw approval');
    await t.ensureVisible(find.text('Withdraw approval').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Withdraw approval').last);
    await t.pumpAndSettle();
    expect(find.text('Share recap'), findsNothing);
    expect(data.actions, ['approve', 'withdraw']);
  });
  testWidgets(
      'Decline, change privacy, and remove the comparison without losing history',
      (t) async {
    screen(t, const Size(640, 345));
    final data = FilmsFixture()
      ..mine = false
      ..status = 'pending'
      ..fields = ['taste'];
    await data.open(t, page: page, scale: 1.25);
    await press(t, 'Review your 2026 recap');
    await press(t, 'Decline');
    await press(t, 'Decline request');
    expect(data.status, 'declined');
    expect(find.text('Share recap'), findsNothing);
    await press(t, 'You & Sophie');
    await press(t, 'Only you two · Privacy');
    await press(t, 'Ratings and taste');
    await press(t, 'Save preferences');
    expect(data.preferences['ratings'], isFalse);
    expect(find.text('75% taste match'), findsNothing);
    await press(t, '4 films together');
    expect(find.text('Alien'), findsOneWidget);
    expect(find.text('9'), findsNothing);
  });
  testWidgets(
      'Stale approval is refused before export and server state is refreshed',
      (t) async {
    final data = FilmsFixture()
      ..status = 'approved'
      ..fields = ['taste']
      ..expired = true;
    await data.open(t, page: page);
    await press(t, 'See your 2026 recap');
    final view = t.widget<FilmRecapView>(find.byType(FilmRecapView));
    expect(await view.c.checkExport(view.h), isFalse);
    await t.pumpAndSettle();
    expect(data.actions, ['share']);
    expect(find.text('Share recap'), findsNothing);
  });
  testWidgets(
      'Copy sends an approved PNG through the platform channel only after verification',
      (t) async {
    screen(t, const Size(390, 844));
    final data = FilmsFixture()
      ..status = 'approved'
      ..fields = ['names', 'posters', 'taste'];
    const channel = MethodChannel('flixie/recap_image');
    final messenger = t.binding.defaultBinaryMessenger;
    Uint8List? image;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'copy');
      expect(data.actions, ['share']);
      image = call.arguments as Uint8List;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await data.open(t, page: page);
    await press(t, 'See your 2026 recap');
    await press(t, 'Share recap');
    await t.ensureVisible(find.text('Copy image'));
    await t.tap(find.text('Copy image'));
    // Rasterisation and PNG encoding run on the real engine clock.
    for (var i = 0; i < 100 && image == null; i++) {
      await t.pump(const Duration(milliseconds: 100));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
    }
    expect(image?.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
  });
  testWidgets('An open recap sheet cannot retain approval across backgrounding',
      (t) async {
    final data = FilmsFixture()
      ..status = 'approved'
      ..fields = ['names'];
    await data.open(t, page: page);
    await press(t, 'See your 2026 recap');
    await press(t, 'Share recap');
    expect(find.text('Copy image'), findsOneWidget);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await t.pump();
    data.status = 'draft';
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(find.text('Copy image'), findsNothing);
    expect(find.text('Share recap'), findsNothing);
    expect(find.text('Ask Sophie to approve'), findsOneWidget);
    expect(data.actions, isEmpty);
  });
}
