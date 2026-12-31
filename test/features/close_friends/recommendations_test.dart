import '../../support/watchlist_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/close_friends/presentation/pages/recommendations_page.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/close_friends_sheet.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/recommended_by.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/watchlist_screen.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/recommend_title_sheet.dart';
import 'package:flixie_app/features/sharing/presentation/media_chat_share.dart';
import 'recommendations_journey.dart';

void main() {
  setUpAll(() async {
    WidgetController.hitTestWarningShouldBeFatal = true;
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });
  void screen(WidgetTester t, Size size) {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
  }

  testWidgets(
      'A combined invite hides the pick until acceptance and saves it separately',
      (t) async {
    screen(t, const Size(390, 844));
    await combinedInviteJourney(t);
  });
  testWidgets(
      'A dismissed pick can be reopened from Recommendations and declined',
      (t) async {
    screen(t, const Size(320, 640));
    final data = SuggestionsFixture()
      ..incoming = true
      ..withPick = true;
    data.members.clear();
    await data.open(t,
        scale: 1.5,
        page: Scaffold(
            body: SingleChildScrollView(
                child: Column(children: [
          CloseFriendsEntry(person: FriendshipUser.fromJson(priya)),
          const RecommendationsEntry(),
        ]))));
    await press(t, 'Accept');
    expect(find.text('Alien'), findsOneWidget);
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    expect(data.decisions, isEmpty);
    await press(t, 'Recommendations');
    expect(find.textContaining('first horror night'), findsOneWidget);
    await press(t, 'Decline');
    expect(data.members, contains('p'));
    expect(data.decisions, {'attached': 'decline'});
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Share keeps the film and a profile shortcut preselects its friend',
      (t) async {
    screen(t, const Size(390, 844));
    const media = ChatShareMedia(id: 348, title: 'Alien');
    final data = SuggestionsFixture();
    await data.open(t,
        page: Scaffold(
            body: Builder(
                builder: (context) => Column(children: [
                      TextButton(
                          onPressed: () => MediaChatShare(context).show(media),
                          child: const Text('Share')),
                      TextButton(
                          onPressed: () => showRecommendationComposer(
                              context, media,
                              recipientId: 'p'),
                          child: const Text('Profile')),
                    ]))));
    await press(t, 'Share');
    await press(t, 'Recommend to a Close Friend');
    expect(find.text('Add a Close Friend'), findsOneWidget);
    await press(t, 'Priya');
    expect(find.text('Alien'), findsOneWidget);
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    await press(t, 'Profile');
    expect(find.text('Add a Close Friend'), findsNothing);
    await press(t, 'Send to Priya');
    expect(data.sent.single,
        {'recipientId': 'p', 'type': 'movie', 'titleId': 348});
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Accept a show, decline a film and see the sender on Watchlist',
      (t) async {
    screen(t, const Size(390, 844));
    await recommendationsJourney(t);
  });
  testWidgets(
      'restored notes and Close Friends filter combine with media, search and clear',
      (t) async {
    screen(t, const Size(390, 1480));
    final data = SuggestionsFixture()..withSavedTitles();
    await data.open(t, page: const WatchlistScreen());
    expect(find.textContaining('Black Mirror'), findsOneWidget);
    expect(find.text('“For our next horror night.”'), findsOneWidget);
    expect(find.text('Manual save'), findsOneWidget);
    await openWatchlistFilters(t);
    await chooseWatchlistFilter(t, 'Close Friends');
    await press(t, 'All Close Friends');
    await applyWatchlistFilters(t);
    expect(find.text('Manual save'), findsNothing);
    expect(find.text('Alien'), findsOneWidget);
    expect(find.text('Severance'), findsOneWidget);
    await press(t, 'Films');
    expect(find.text('Severance'), findsNothing);
    expect(find.text('Alien'), findsOneWidget);
    await press(t, 'All');
    await press(t, 'Close Friends');
    await press(t, 'James');
    expect(find.text('From James'), findsOneWidget);
    expect(find.text('Alien'), findsOneWidget);
    expect(find.text('Severance'), findsNothing);
    await t.enterText(find.byType(TextField).first, 'Severance');
    await t.pumpAndSettle();
    expect(find.text('No watchlist matches'), findsOneWidget);
    await press(t, 'Clear filters');
    expect(find.text('Manual save'), findsOneWidget);
    expect(find.text('Severance'), findsOneWidget);
    expect(find.text('From James'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
      'removing the selected friend resets the filter and keeps their note',
      (t) async {
    screen(t, const Size(390, 1480));
    final data = SuggestionsFixture()..withSavedTitles();
    await data.open(t, page: const WatchlistScreen());
    await openWatchlistFilters(t);
    await chooseWatchlistFilter(t, 'Close Friends');
    await press(t, 'Sophie');
    await applyWatchlistFilters(t);
    expect(find.text('Manual save'), findsNothing);
    await watchlistOption(t, 'Close Friends');
    await t.pumpAndSettle();
    await t.enterText(
        find.widgetWithText(TextField, 'Search friends'), 'sophie');
    await t.pumpAndSettle();
    await press(t, 'Remove');
    await press(t, 'Remove from Close Friends');
    await press(t, 'Done');
    expect(data.members, isNot(contains('s')));
    expect(find.text('From Sophie'), findsNothing);
    expect(find.text('Manual save'), findsOneWidget);
    expect(find.textContaining('Black Mirror'), findsOneWidget);
    await openWatchlistFilters(t);
    await chooseWatchlistFilter(t, 'Close Friends');
    expect(find.text('Sophie'), findsNothing);
    await press(t, 'All Close Friends');
    await applyWatchlistFilters(t);
    expect(find.text('Alien'), findsOneWidget);
    expect(find.text('Severance'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('a narrow phone with large text gives the note the full row',
      (t) async {
    screen(t, const Size(320, 640));
    final data = SuggestionsFixture()..withSavedTitles();
    await data.open(t, page: const WatchlistScreen(), scale: 1.8, light: true);
    Future<void> reveal(Finder item) => t.scrollUntilVisible(item, 120,
        scrollable: find
            .descendant(
                of: find.byKey(const ValueKey("watchlist-cards")),
                matching: find.byType(Scrollable))
            .first);
    await openWatchlistFilters(t);
    await chooseWatchlistFilter(t, 'Close Friends');
    await press(t, 'Sophie');
    await applyWatchlistFilters(t);
    final note = find.textContaining('Black Mirror');
    await reveal(note);
    expect(t.getSize(note).width, greaterThan(260));
    expect(find.textContaining('horror night'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
      'former friends retain credit but drop out of the filter, blank notes have no quote',
      (t) async {
    screen(t, const Size(1024, 1120));
    final data = SuggestionsFixture()
      ..withSavedTitles()
      ..filmNote = '   ';
    data.members.remove('s');
    await data.open(t, light: true, page: const WatchlistScreen());
    expect(find.textContaining('Black Mirror'), findsOneWidget);
    expect(find.text('Recommended by Sophie'), findsOneWidget);
    expect(find.text('Recommended by James'), findsOneWidget);
    expect(find.textContaining('“'), findsOneWidget);
    await openWatchlistFilters(t);
    await chooseWatchlistFilter(t, 'Close Friends');
    expect(find.text('Sophie'), findsNothing);
    await press(t, 'All Close Friends');
    await applyWatchlistFilters(t);
    expect(find.text('Severance'), findsNothing);
    expect(find.text('Alien'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
      'Search, add, cancel removal, then confirm removal from Close Friends',
      (t) async {
    screen(t, const Size(390, 844));
    await closeRequestJourney(t);
  });
  testWidgets(
      'profile shows a pending invitation until the other person accepts',
      (t) async {
    final data = SuggestionsFixture()..legacy = true;
    await data.open(t,
        light: true,
        page: Scaffold(
            body: SingleChildScrollView(
                child: CloseFriendsEntry(
                    person: FriendshipUser.fromJson(priya)))));
    expect(find.text('Stop recommendations'), findsOneWidget);
    await press(t, 'Add to Close Friends');
    await press(t, 'Send request');
    expect(find.text('Request sent'), findsOneWidget);
    expect(data.members, isNot(contains('p')));
    expect(find.text('Star friend'), findsNothing);
    expect(find.text('Unstar friend'), findsNothing);
  });
  testWidgets('Decline from a friend’s profile keeps the ordinary friendship',
      (t) async {
    screen(t, const Size(320, 568));
    final data = SuggestionsFixture()..incoming = true;
    await data.open(t,
        scale: 1.6,
        page: Scaffold(
            body: SingleChildScrollView(
                child: CloseFriendsEntry(
                    person: FriendshipUser.fromJson(priya)))));
    await press(t, 'Decline');
    expect(data.responses, ['decline']);
    expect(find.text('Add to Close Friends'), findsOneWidget);
    expect(data.members, isNot(contains('p')));
  });
  testWidgets(
      'only eligible recipients, retry keeps the note and sends the right show',
      (t) async {
    final data = SuggestionsFixture()..reject = true;
    await data.open(t);
    await press(t, 'Recommend to a friend');
    expect(find.text('Sophie'), findsNothing);
    await press(t, 'Priya');
    await t.enterText(find.byType(TextField), '  Try the first episode!  ');
    await press(t, 'Send to Priya');
    expect(find.text('Check your note and try again.'), findsOneWidget);
    data.reject = false;
    await press(t, 'Send to Priya');
    expect(data.sent.last, {
      'type': 'show',
      'titleId': 95396,
      'recipientId': 'p',
      'note': 'Try the first episode!'
    });
    expect(find.text('Recommended Severance to Priya.'), findsOneWidget);
  });
  testWidgets('no permission gives no Send action', (t) async {
    final data = SuggestionsFixture()..targets = [];
    await data.open(t);
    await press(t, 'Recommend to a friend');
    expect(find.textContaining('Become Close Friends'), findsOneWidget);
    expect(find.text('Send recommendation'), findsNothing);
  });
  for (final size in [
    const Size(320, 640),
    const Size(844, 390),
    const Size(1024, 1366)
  ]) {
    testWidgets('manager, sender and inbox at $size and double text',
        (t) async {
      screen(t, size);
      final data = SuggestionsFixture();
      await data.open(t, scale: 2, light: true);
      await press(t, 'Close Friends');
      await press(t, 'Add');
      await press(t, 'Send request');
      expect(find.text('Cancel request'), findsOneWidget);
      await press(t, 'Done');
      await press(t, 'Recommend to a friend');
      await press(t, 'Priya');
      await t.enterText(find.byType(TextField), 'Test');
      await press(t, 'Send to Priya');
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      final other = SuggestionsFixture();
      await other.open(t,
          scale: 2,
          light: true,
          page: const Scaffold(
              body: SingleChildScrollView(
                  child: Column(children: [
            RecommendationsEntry(),
            RecommendedBy(titleId: 95396),
            RecommendedBy(titleId: 95396, isShow: true)
          ]))));
      await press(t, 'Recommendations');
      await t.scrollUntilVisible(find.text('Accept').first, 130,
          scrollable: find.byType(Scrollable).first);
      await press(t, 'Accept');
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Recommended by Sophie'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
