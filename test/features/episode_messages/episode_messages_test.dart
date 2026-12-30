import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/core/auth/notification_deep_link.dart';
import 'package:flixie_app/core/utils/notification_destination.dart';
import 'package:flixie_app/features/episode_messages/presentation/pages/episode_composer.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_episode_card.dart';
import 'package:flixie_app/features/profile/presentation/widgets/notification_inbox_card.dart';
import 'package:flixie_app/models/notification.dart';
import 'package:flixie_app/models/show.dart';
import '../close_friends/recommendations_journey.dart' show press;
import 'episode_messages_journey.dart';

void main() {
  testWidgets('log only this episode, explicitly read, reply and relock',
      (t) => episodeJourney(t));
  testWidgets('small phone and large text keep the watch controls reachable',
      (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 568);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    await episodeJourney(t, scale: 1.65);
  });
  testWidgets(
      'catch-up only when chosen, retry a partial save without opening early',
      (t) async {
    final f = EpisodeFixture()..failEarlier = true;
    await f.start(t);
    await press(t, 'Locked until you log it');
    await press(t, 'Log episode 6');
    await press(t, 'Through episode 6');
    await press(t, 'Mark episodes as watched');
    expect(f.logged, [604]);
    expect(f.opens, 0);
    expect(find.textContaining('Some earlier watches'), findsOneWidget);
    f.failEarlier = false;
    await press(t, 'Log episode 6');
    await press(t, 'Through episode 6');
    await press(t, 'Mark episodes as watched');
    expect(f.logged, [604, 605, 606]);
    expect(f.opens, 0);
    await press(t, 'Undo watch');
    await press(t, 'Remove watch');
    expect(f.logged, [604, 605]);
  });
  testWidgets(
      'existing watch still needs Read, a correction on another device relocks',
      (t) async {
    final f = EpisodeFixture()..logged.add(606);
    await f.start(t);
    await press(t, 'Ready to read');
    expect(f.opens, 0);
    f.logged.clear();
    await press(t, 'Read message');
    expect(find.text(secret), findsNothing);
    expect(find.text('Log episode 6'), findsOneWidget);
  });
  testWidgets('hide on background and recheck Close Friends on resume',
      (t) async {
    final f = EpisodeFixture()
      ..logged.add(606)
      ..read = true;
    await f.start(t);
    await press(t, 'Read');
    expect(find.text(secret), findsOneWidget);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pump();
    expect(find.text(secret), findsNothing);
    f.available = false;
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(find.text(secret), findsNothing);
    expect(find.textContaining('Couldn’t open'), findsOneWidget);
  });
  testWidgets(
      'a different account cannot see the transcript or a pending reply',
      (t) async {
    final f = EpisodeFixture()
      ..logged.add(606)
      ..read = true;
    await f.start(t);
    await press(t, 'Read');
    await t.enterText(find.byType(TextField), 'Draft for James');
    await t.pumpAndSettle();
    expect(find.text(secret), findsOneWidget);
    f.auth.current = f.auth.current.copyWith(id: 'other');
    f.auth.markActivityChanged();
    await t.pumpAndSettle();
    expect(find.text(secret), findsNothing);
    expect(find.text('Draft for James'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(f.replies, isEmpty);
  });
  testWidgets('log, read and correct a watch in landscape', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(844, 390);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    await episodeJourney(t, scale: 1.3);
  });
  testWidgets('choose a watched episode and one Close Friend, then send',
      (t) async {
    final f = EpisodeFixture();
    const e = TvEpisode(
        id: 606,
        seasonNumber: 2,
        episodeNumber: 6,
        name: 'Episode six',
        watched: true);
    const show = TvShow(id: 95396, name: 'Severance', episodes: [
      e,
      TvEpisode(
          id: 607,
          seasonNumber: 2,
          episodeNumber: 7,
          name: 'Seven',
          watched: true),
      TvEpisode(id: 608, seasonNumber: 2, episodeNumber: 8, name: 'Eight')
    ]);
    await f.start(t,
        home: Scaffold(
            body: Builder(
                builder: (context) => ShowEpisodeCard(
                    episode: e,
                    onOpen: () {},
                    onToggleWatched: () {},
                    isUpdating: false,
                    onMessage: () =>
                        composeEpisodeMessage(context, show, e)))));
    await t.tap(find.byTooltip('Leave a message on episode 6'));
    await t.pumpAndSettle();
    await press(t, 'Season 2 · Episode 6');
    expect(find.text('Season 2 · Episode 8'), findsNothing);
    await press(t, 'Season 2 · Episode 7');
    await press(t, 'Choose a Close Friend');
    await press(t, 'Sophie');
    await t.enterText(find.byType(TextField), '  Did you spot it too?  ');
    await t.pumpAndSettle();
    await press(t, 'Send to Sophie');
    expect(f.sent.single, {
      'id': isNotEmpty,
      'friendId': 's',
      'episodeId': 607,
      'episode': 7,
      'season': 2,
      'showId': 95396,
      'text': 'Did you spot it too?'
    });
    expect(find.text('Episode message sent to Sophie.'), findsOneWidget);
  });
  test('inbox and push both route to the protected thread, ignoring bad paths',
      () {
    const data = {
      'type': 'EPISODE_MESSAGE',
      'event': 'EPISODE_REPLY',
      'episodeThreadId': 'thread',
      'route': '/notifications',
      'senderId': 'j'
    };
    const safe = 'James replied about Severance · S2 E6';
    final n = FlixieNotification.fromJson({
      'type': 'EPISODE_MESSAGE',
      'message': safe,
      'data': data,
      'userId': 'viewer',
      'linkId': 'thread'
    });
    expect(notificationHeadline(n), safe);
    expect(notificationDestination(n), '/episode-messages/thread');
    expect(notificationDeepLinkPath(data), '/episode-messages/thread');
    expect(notificationDeepLinkPath({...data, 'episodeThreadId': '../plans'}),
        '/episode-messages');
  });
}
