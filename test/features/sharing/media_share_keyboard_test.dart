import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/sharing/models/chat_share_media.dart';
import 'package:flixie_app/features/sharing/presentation/media_share_session.dart';
import 'package:flixie_app/features/sharing/presentation/widgets/friend_share_composer.dart';
import 'package:flixie_app/features/sharing/presentation/widgets/group_share_composer.dart';
import 'package:flixie_app/features/sharing/presentation/widgets/media_share_sheet.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixture.dart';

const _movie = ChatShareMedia(id: 348, title: 'Alien');

class RecordingShareSession extends MediaShareSession {
  RecordingShareSession(super.auth);
  String? recipient;
  String? message;

  @override
  Future<void> shareDirect({
    required ChatShareMedia movie,
    required Friendship friend,
    required String message,
  }) async {
    if (!isCurrent) throw StateError('Account changed');
    recipient = friend.friendUser!.id;
    this.message = message;
  }

  @override
  Future<void> shareGroup({
    required ChatShareMedia movie,
    required Group group,
    required String message,
  }) async {
    if (!isCurrent) throw StateError('Account changed');
    recipient = group.id;
    this.message = message;
  }
}

void main() {
  for (final scenario in [
    (size: const Size(320, 640), scale: 1.0, keyboard: 290.0),
    (size: const Size(390, 844), scale: 1.0, keyboard: 336.0),
    (size: const Size(430, 932), scale: 2.0, keyboard: 340.0),
    (size: const Size(844, 390), scale: 1.0, keyboard: 170.0),
    (size: const Size(834, 1194), scale: 2.0, keyboard: 360.0),
  ]) {
    testWidgets('friend message remains above keyboard and sends at $scenario',
        (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = scenario.size;
      addTearDown(t.view.reset);
      final auth = ShareAuth();
      final session = RecordingShareSession(auth);
      addTearDown(auth.dispose);
      addTearDown(session.dispose);
      final friends = FriendsData.fromJson(friendsPayload(20)).friendships;
      await _open(t,
          scale: scenario.scale,
          child: FriendShareComposer(
              movie: _movie, friends: friends, session: session));

      await t.enterText(find.byType(TextField).first, 'OdysseyFan2');
      await t.pumpAndSettle();
      await t.tap(find.text('OdysseyFan2', findRichText: false).last);
      await t.pumpAndSettle();
      expect(
          t
              .widget<ProfileAvatarView>(find.byType(ProfileAvatarView))
              .profileBadges,
          ['FOUNDER']);
      await t.enterText(find.byType(TextField).first, '');
      await t.pumpAndSettle();
      final message = find.byType(TextField).last;
      await t.ensureVisible(message);
      await t.tap(message);
      await t.pump();
      t.view.viewInsets = FakeViewPadding(bottom: scenario.keyboard);
      await t.pumpAndSettle();
      final keyboardTop = scenario.size.height - scenario.keyboard;
      expect(t.getRect(message).bottom, lessThanOrEqualTo(keyboardTop));
      await t.enterText(message, 'Alien tonight?');
      await t.pumpAndSettle();
      expect(t.getRect(message).top, greaterThanOrEqualTo(0));
      expect(t.getRect(message).bottom, lessThanOrEqualTo(keyboardTop));

      final send = find.widgetWithText(ElevatedButton, 'Share in direct chat');
      await t.ensureVisible(send);
      await t.pumpAndSettle();
      expect(t.getRect(send).bottom, lessThanOrEqualTo(keyboardTop));
      await t.tap(send);
      await t.pumpAndSettle();
      expect(session.recipient, 'friend-2');
      expect(session.message, 'Alien tonight?');
      expect(find.text('Share to friend'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('group composer keeps its draft above keyboard and can send',
      (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    final auth = ShareAuth();
    final session = RecordingShareSession(auth);
    addTearDown(auth.dispose);
    addTearDown(session.dispose);
    await _open(t,
        child: GroupShareComposer(
            movie: _movie,
            groups: groupsPayload(20).map(Group.fromJson).toList(),
            session: session));
    final message = find.byType(TextField);
    await t.ensureVisible(message);
    await t.tap(message);
    await t.pump();
    t.view.viewInsets = const FakeViewPadding(bottom: 336);
    await t.pumpAndSettle();
    await t.enterText(message, 'Alien club night');
    await t.pumpAndSettle();
    expect(t.getRect(message).bottom, lessThanOrEqualTo(508));
    final send = find.byType(ElevatedButton);
    await t.ensureVisible(send);
    await t.tap(send);
    await t.pumpAndSettle();
    expect(session.recipient, 'group-0');
    expect(session.message, 'Alien club night');
    expect(t.takeException(), isNull);
  });

  testWidgets('changing account while editing removes the old send action',
      (t) async {
    final auth = ShareAuth();
    final session = RecordingShareSession(auth);
    addTearDown(auth.dispose);
    addTearDown(session.dispose);
    await _open(t,
        child: FriendShareComposer(
            movie: _movie,
            friends: FriendsData.fromJson(friendsPayload(5)).friendships,
            session: session));
    await t.ensureVisible(find.byType(TextField).last);
    await t.enterText(find.byType(TextField).last, 'Private draft');
    auth.change('someone-else');
    await t.pumpAndSettle();
    expect(find.text('Account changed. Close this sheet to continue.'),
        findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
    expect(session.message, isNull);
  });
}

Future<void> _open(WidgetTester t,
    {required Widget child, double scale = 1}) async {
  await t.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!),
      home: Scaffold(
          body: Builder(
              builder: (context) => TextButton(
                  onPressed: () => showMediaShareSheet<void>(
                      context: context, builder: (_) => child),
                  child: const Text('Open share'))))));
  await t.tap(find.text('Open share'));
  await t.pumpAndSettle();
}
