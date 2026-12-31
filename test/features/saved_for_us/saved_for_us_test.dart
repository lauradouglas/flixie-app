import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/saved_for_us/data/saved_for_us_service.dart';
import 'package:flixie_app/features/saved_for_us/models/pair_collection.dart';
import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';
import 'package:flixie_app/features/saved_for_us/presentation/pages/saved_for_us_page.dart';
import 'package:flixie_app/features/saved_for_us/presentation/widgets/collection_friends.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/watch_plans/models/unified_watch_plan.dart';
import '../close_friends/recommendations_journey.dart' show press;
import '../../support/unified_plan_fixture.dart';
import 'saved_for_us_journey.dart';

class _DelayedService extends SavedForUsService {
  final response = Completer<List<PairFriend>>();
  @override
  Future<List<PairFriend>> friends() => response.future;
}

class _SlowCollection extends PairFixture {
  final sophie = Completer<void>();
  int friendReads = 0;

  @override
  Future<http.Response> respond(http.Request req) async {
    if (req.url.path.endsWith('/saved-for-us')) friendReads++;
    if (req.url.path.endsWith('/saved-for-us/s')) await sophie.future;
    return super.respond(req);
  }
}

class _WithSavedTitles extends PairFixture {
  @override
  Future<http.Response> respond(http.Request req) async {
    if (!req.url.path.endsWith('/viewer/watchlists')) return super.respond(req);
    return http.Response(
        jsonEncode({
          'ownerId': 'viewer',
          'nextCursor': null,
          'movieWatchlistWithWatchedStatus': [
            {
              'id': 'm',
              'movieId': 348,
              'movie': PairFixture.movie,
              'watched': false
            }
          ],
          'showWatchlistWithWatchedStatus': [
            {
              'id': 't',
              'showId': 348,
              'show': PairFixture.show,
              'watched': false
            }
          ],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'});
  }
}

void main() {
  void size(WidgetTester t, Size size) {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
  }

  testWidgets(
      'Accepting does not schedule, Start a Watch Plan preselects friend and movie',
      (t) async {
    size(t, const Size(390, 844));
    await pairJourney(t);
  });
  testWidgets('Switching collections keeps Saved for us open on Watchlist',
      (t) async {
    size(t, const Size(402, 874));
    await switchCollectionsJourney(t);
  });
  testWidgets('Rapid taps never show an earlier collection under another name',
      (t) async {
    size(t, const Size(402, 874));
    final f = _SlowCollection()
      ..includeJames = true
      ..declined = true;
    await f.launch(t);
    await press(t, 'Saved for us');
    final reads = f.friendReads;
    String? selection() =>
        t.widget<CollectionFriends>(find.byType(CollectionFriends)).selectedId;
    await t.tap(find.text('Sophie'));
    await t.pump();
    expect(selection(), 's');
    expect(find.text('Alien'), findsNothing);
    // Tap again while the progress indicator is still animating.
    await t.tap(find.text('James'));
    await t.pumpAndSettle();
    expect(selection(), 'j');
    expect(find.text('Alien'), findsOneWidget);
    f.sophie.complete();
    await t.pumpAndSettle();
    expect(selection(), 'j');
    expect(find.text('Alien'), findsOneWidget);
    expect(find.text('Severance'), findsNothing);
    expect(f.friendReads, reads);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
      'Friends scroll, distinguish duplicate names and retain borders at large text',
      (t) async {
    size(t, const Size(320, 640));
    final friends = [
      for (var i = 0; i < 7; i++)
        PairFriend.fromJson({
          'user': {...PairFixture.person, 'id': '$i', 'username': 'sophie$i'},
          'incoming': i == 6 ? 3 : 0,
          'outgoing': 0
        })
    ];
    String? picked;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: MediaQuery(
      data: const MediaQueryData(textScaler: TextScaler.linear(2)),
      child: CollectionFriends(
          friends: friends, selectedId: '6', onSelect: (id) => picked = id),
    ))));
    await t.pumpAndSettle();
    expect(find.text('@sophie6').hitTestable(), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(
        t
            .widget<ProfileAvatarView>(find.byType(ProfileAvatarView).last)
            .profileBadges,
        ['OG_USER']);
    await t.drag(find.byType(SingleChildScrollView), const Offset(1400, 0));
    await t.pumpAndSettle();
    await t.tap(find.text('@sophie0'));
    expect(picked, '0');
    expect(t.takeException(), isNull);
  });
  test('A late response cannot expose a previous account’s friends', () async {
    final service = _DelayedService();
    final state = SavedForUsController(service: service)..sync('first');
    addTearDown(state.dispose);
    final pending = state.load();
    state.sync('another');
    service.response.complete([
      PairFriend.fromJson(
          {'user': PairFixture.person, 'incoming': 1, 'outgoing': 0})
    ]);
    await pending;
    expect(state.count, 0);
    expect(state.friends, isEmpty);
    expect(state.collection, isNull);
  });
  for (final sizeCase in [const Size(320, 640), const Size(844, 390)]) {
    testWidgets('View Watch Plan reopens the existing plan at $sizeCase',
        (t) async {
      size(t, sizeCase);
      final f = PairFixture()
        ..accepted = true
        ..existingPlan = 'example-plan';
      await f.launch(t, scale: sizeCase.width == 320 ? 2 : 1);
      await t
          .ensureVisible(find.byKey(const ValueKey('watchlist-view-shared')));
      await press(t, 'Saved for us');
      await t.scrollUntilVisible(find.text('View Watch Plan'), 110,
          scrollable: find
              .descendant(
                  of: find.byType(SavedForUsPage),
                  matching: find.byType(Scrollable))
              .first);
      await press(t, 'View Watch Plan');
      expect(find.text('Opened existing plan flow'), findsOneWidget);
      expect(f.openedPlan, 'example-plan');
      expect(f.plans, isEmpty);
      await t.pumpWidget(const SizedBox());
    });
  }
  testWidgets(
      'Personal save invites preserve the note across retry, do not send a plan',
      (t) async {
    size(t, const Size(320, 640));
    final f = PairFixture()..failed = true;
    await f.launch(t, action: true, scale: 1.6);
    await press(t, 'Save this for us');
    await press(t, 'Sophie');
    await t.enterText(find.byType(TextField), ' Sunday? ');
    await press(t, 'Invite Sophie');
    expect(find.textContaining('Check the message'), findsOneWidget);
    f.failed = false;
    await press(t, 'Invite Sophie');
    expect(f.calls.last, {
      'id': f.calls.first['id'],
      'note': 'Sunday?',
      'type': 'show',
      'titleId': 348
    });
    expect(f.plans, isEmpty);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
      'Choosing the same friend twice opens the request without sending a duplicate',
      (t) async {
    size(t, const Size(390, 844));
    final f = PairFixture();
    await f.launch(t, action: true);
    await press(t, 'Save this for us');
    await press(t, 'Sophie');
    expect(find.textContaining('You both saved Severance'), findsOneWidget);
    await press(t, 'Invite Sophie');
    await press(t, 'Save this for us');
    await press(t, 'Sophie');
    expect(find.text('Invite Sophie'), findsNothing);
    await press(t, 'View request');
    expect(find.text('Cancel request'), findsOneWidget);
    expect(f.calls, hasLength(1));
    expect(f.plans, isEmpty);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
      'Add from Watchlist skips the agreed film but keeps the show with that same ID',
      (t) async {
    size(t, const Size(390, 844));
    final f = _WithSavedTitles()..accepted = true;
    await f.launch(t);
    await press(t, 'Saved for us');
    await press(t, 'Save for us');
    expect(find.text('Add from Watchlist'), findsOneWidget);
    expect(find.text('Alien').hitTestable(), findsNothing);
    await t.tap(find.text('Severance').hitTestable());
    await t.pumpAndSettle();
    await press(t, 'Invite Sophie');
    expect(f.calls.single['type'], 'show');
    expect(f.calls.single['titleId'], 348);
    expect(f.plans, isEmpty);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('Decline, open a matching TV show and plan without a film ID',
      (t) async {
    size(t, const Size(1024, 1100));
    final f = PairFixture();
    await f.launch(t);
    await press(t, 'Saved for us');
    await press(t, 'Decline');
    expect(f.declined, true);
    expect(find.textContaining('Friday at mine'), findsNothing);
    expect(find.text('Sophie watched Arrival'), findsOneWidget);
    expect(find.text('On both Watchlists'), findsOneWidget);
    await press(t, 'Severance');
    await press(t, 'Start a Watch Plan');
    await press(t, 'Invite Sophie');
    expect(f.plans.single['movies'], isEmpty);
    expect(f.plans.single['showId'], 348);
    expect(f.plans.single['friendIds'], ['s']);
    expect(f.plans.single['version'], 2);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
      'Confirming a joint watch needs the other person, cancellation and privacy work',
      (t) async {
    size(t, const Size(390, 844));
    final f = PairFixture()..accepted = true;
    await f.launch(t);
    await press(t, 'Saved for us');
    await press(t, 'Alien');
    await press(t, 'Log a watch');
    await press(t, 'Yesterday');
    await press(t, 'Ask Sophie to confirm');
    expect(f.calls.single['watchedOn'], isNotNull);
    expect(find.textContaining('Waiting for Sophie'), findsOneWidget);
    await t.scrollUntilVisible(find.textContaining('Past Lives'), 120,
        scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('Past Lives'), findsOneWidget);
    await t.scrollUntilVisible(find.text('View request'), -120,
        scrollable: find.byType(Scrollable).first);
    await press(t, 'View request');
    await t.tap(find.text('Cancel request').hitTestable());
    await t.pumpAndSettle();
    expect(f.outgoing, isNull);
    await t.scrollUntilVisible(find.text('Matching on'), -120,
        scrollable: find.byType(Scrollable).first);
    await press(t, 'Matching on');
    await press(t, 'Cancel');
    expect(f.sharing, true);
    expect(find.text('Matching Watchlists'), findsNothing);
    await press(t, 'Matching on');
    await press(t, 'Stop sharing matches');
    expect(f.sharing, false);
    expect(find.text('Sophie watched Arrival'), findsNothing);
    expect(find.text('You both said yes'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  test(
      'Show plans keep show metadata and are eligible for confirmation without a film',
      () {
    final p = UnifiedWatchPlan.fromJson({
      ...unifiedPlanJson(),
      'films': [],
      'selectedMovieId': null,
      'show': PairFixture.show
    });
    expect(p.title, 'Severance');
    expect(p.film, isNull);
    expect(p.show!.isShow, true);
    expect(p.canConfirm, true);
  });
}
