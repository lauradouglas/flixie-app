import 'package:flixie_app/features/close_friends/presentation/controllers/close_friends_controller.dart';
import 'package:flixie_app/features/profile/presentation/controllers/friend_profile_controller.dart';
import 'package:flixie_app/features/profile/presentation/friend_profile_action_flow.dart';
import 'package:flixie_app/features/profile/presentation/widgets/friend_profile_header.dart';
import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';
import 'package:flixie_app/features/social/presentation/widgets/people_directory.dart';
import 'package:provider/provider.dart';
import '../saved_for_us/saved_for_us_journey.dart' show PairFixture;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'directory_journey.dart';
import 'recommendations_journey.dart';

void main() {
  testWidgets('Invite one friend and then select two others in Friends',
      directoryJourney);
  testWidgets(
      'Selections survive search, partial failure retries only the failed person',
      (t) async {
    final data = DirectoryFixture()..fail = 'p';
    await data.open(t, page: data.directory);
    await press(t, 'Add');
    await selectInvite(t, 'a');
    await t.enterText(find.byType(TextField).last, 'priya');
    await t.pumpAndSettle();
    await selectInvite(t, 'p');
    await press(t, 'Send 2 invites');
    expect(data.requests, unorderedEquals(['p', 'a']));
    expect(
        find.textContaining('1 sent. Couldn’t invite Priya.'), findsOneWidget);
    expect(find.byKey(const ValueKey('invite-option-a')), findsNothing);
    data.fail = null;
    await press(t, 'Send 1 invite');
    expect(data.requests.where((p) => p == 'a'), hasLength(1));
    expect(data.requests.where((p) => p == 'p'), hasLength(2));
    expect(find.text('Sent'), findsNWidgets(2));
  });

  testWidgets(
      'Review a request and see the new Close Friend without refreshing',
      (t) async {
    final data = DirectoryFixture()..incoming = true;
    await data.open(t, page: data.directory);
    await press(t, 'Review');
    expect(find.textContaining('sender will be notified'), findsOneWidget);
    await press(t, 'Accept');
    expect(data.responses, ['accept']);
    await t.tap(find.byTooltip('Close').last);
    await t.pumpAndSettle();
    expect(find.text('Review'), findsNothing);
    expect(find.text('@priyaplays'), findsNothing);
    await press(t, 'Priya');
    expect(find.text('Your friendship in films'), findsOneWidget);
    expect(find.text('Recommend a title'), findsOneWidget);
    expect(find.text('@priyaplays'), findsOneWidget);
  });

  testWidgets(
      'Invites hides an attached title until acceptance, then shows the separate decision',
      (t) async {
    final data = DirectoryFixture()
      ..incoming = true
      ..withPick = true;
    await data.open(t, page: data.directory);
    await press(t, 'Invites');
    expect(find.textContaining('Priya wants to be your Close Friend'),
        findsOneWidget);
    expect(find.text('Alien'), findsNothing);
    await press(t, 'Accept');
    expect(find.text('Alien'), findsOneWidget);
    expect(data.decisions, isEmpty);
    await press(t, 'Decline');
    expect(data.decisions, {'attached': 'decline'});
    expect(data.members, contains('p'));
  });

  testWidgets('An unavailable pair never opens another friend’s collection',
      (t) async {
    final data = PairFixture();
    final people = DirectoryFixture();
    addTearDown(people.auth.dispose);
    await data.open(t, page: people.directory, pairs: true);
    await press(t, 'James');
    await press(t, 'Saved for us');
    expect(find.text('Manage Close Friends'), findsOneWidget);
    expect(find.text('“Friday at mine?”'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Shortcut invites the selected person with a TV recommendation',
      (t) async {
    final data = DirectoryFixture();
    await data.open(t, page: data.directory);
    final invite = find.byKey(const ValueKey('invite-p'));
    await t.ensureVisible(invite);
    await t.tap(invite);
    await t.pumpAndSettle();
    await press(t, 'Include a recommendation');
    await t.enterText(find.byType(TextField).last, 'Sever');
    await t.pumpAndSettle();
    await press(t, 'Severance');
    expect(find.textContaining('Priya will see the title'), findsOneWidget);
    expect(data.invitationBodies, isEmpty);
    await press(t, 'Send invite & recommendation');
    expect(data.invitationBodies.single, {
      'friendId': 'p',
      'recommendation': {'type': 'show', 'titleId': 95396}
    });
    expect(find.text('Sent'), findsOneWidget);
    expect(data.requests, isEmpty);
  });

  testWidgets(
      'An ordinary friend’s profile offers a direct invite and then its status',
      (t) async {
    final data = DirectoryFixture();
    final profile = FriendProfileController(auth: data.auth, subjectId: 'p')
      ..user =
          owner.copyWith(id: 'p', firstName: 'Priya', username: 'priyaplays')
      ..friendshipStatusLoading = false
      ..friendshipStatus = FriendshipStatus.friends;
    await data.open(t,
        page: Scaffold(
            body: SingleChildScrollView(
                child: Builder(
                    builder: (context) => FriendProfileActions(
                        controller: profile,
                        flow: FriendProfileActionFlow(context, profile))))));
    addTearDown(profile.dispose);
    await t
        .element(find.byType(FriendProfileActions))
        .read<CloseFriendsController>()
        .loadMembers();
    await t.pumpAndSettle();
    expect(find.text('Invite with a recommendation'), findsOneWidget);
    await press(t, 'Send Close Friend invite');
    expect(data.requests, ['p']);
    expect(find.text('Close Friend invite sent'), findsOneWidget);
    expect(find.text('Send Close Friend invite'), findsNothing);
  });

  testWidgets(
      'Avatar actions change matching only after confirmation and open the right collection',
      (t) async {
    final data = PairFixture()..includeJames = true;
    final people = DirectoryFixture();
    addTearDown(people.auth.dispose);
    await data.open(t, page: people.directory, pairs: true);
    final saved =
        t.element(find.byType(PeopleDirectory)).read<SavedForUsController>();
    await saved.load(open: true, friendId: 'j');
    await t.pumpAndSettle();
    await press(t, 'Sophie');
    expect(saved.activeFriendId, 'j');
    await press(t, 'Watchlist matching');
    expect(data.sharing, isTrue);
    await press(t, 'Stop sharing matches');
    expect(data.sharing, isFalse);
    expect(find.text('Off for you'), findsOneWidget);
    expect(saved.activeFriendId, 'j');
    await press(t, 'Saved for us');
    expect(saved.activeFriendId, 's');
    expect(find.text('Friends'), findsOneWidget);
    expect(find.text('“Friday at mine?”'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Search by handle, check the Sent row, then cancel the pending invite',
      (t) async {
    final data = DirectoryFixture()..outgoingInvite = true;
    await data.open(t, page: data.directory);
    await t.enterText(find.byType(TextField), '@priyaplays');
    await t.pumpAndSettle();
    expect(find.text('James'), findsNothing);
    await press(t, 'Sent');
    await press(t, 'Cancel request');
    expect(data.responses, ['cancel']);
    expect(find.text('No pending invites.'), findsOneWidget);
    await t.tap(find.byTooltip('Close').last);
    await t.pumpAndSettle();
    expect(find.text('Invite'), findsOneWidget);
  });

  for (final size in const [Size(320, 640), Size(740, 320), Size(1024, 880)]) {
    testWidgets(
        'Avatar shortcuts and multi-select wrap at $size with double text',
        (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final data = DirectoryFixture();
      await data.open(t, scale: 2, page: data.directory);
      await press(t, 'James');
      expect(find.text('Recommend a title'), findsOneWidget);
      await t.tap(find.byTooltip('Close').last);
      await t.pumpAndSettle();
      await press(t, 'Add');
      await selectInvite(t, 'a');
      await selectInvite(t, 'm');
      await press(t, 'Send 2 invites');
      expect(data.requests, unorderedEquals(['m', 'a']));
      expect(t.takeException(), isNull);
    });
  }
}
