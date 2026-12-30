import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/episode_messages/presentation/pages/episode_messages_page.dart';
import 'package:flixie_app/features/episode_messages/presentation/pages/episode_thread_page.dart';
import '../../support/api_fixture.dart';
import '../close_friends/recommendations_journey.dart'
    show SuggestionsFixture, press, james, sophie;

const secret = 'That last shot changed everything.';
const revision = '2026-12-29T12:00:00.000Z';

class EpisodeFixture extends SuggestionsFixture {
  final logged = <int>[];
  final patches = <Map>[];
  int opens = 0;
  bool read = false, available = true, failEarlier = false;
  final replies = <Map>[];
  Map<String, dynamic> get preview => {
        'id': 'thread',
        'showId': 95396,
        'title': 'Severance',
        'episodeId': 606,
        'season': 2,
        'episode': 6,
        'friend': james,
        'updatedAt': revision,
        'watched': logged.contains(606),
        if (logged.contains(606) && patches.isNotEmpty)
          'watchedAt': patches.last['watchedAt'],
        'revision': logged.contains(606) ? revision : null,
        'mine': replies.isNotEmpty,
        'unread': !read
      };
  @override
  Future<http.Response> respond(http.Request req) async {
    final path = req.url.path;
    final body = req.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(req.body) as Map<String, dynamic>;
    http.Response send(Object data, [int code = 200]) =>
        http.Response(jsonEncode(data), code,
            headers: {'content-type': 'application/json; charset=utf-8'});
    if (path.endsWith('/close-friends') &&
        req.url.queryParameters['mutual'] == 'true') {
      return send({
        'friends': [james, sophie]
      });
    }
    if (path.contains('/users/viewer/shows/95396/episodes/') &&
        req.method == 'PATCH') {
      final episode = int.parse(req.url.pathSegments.reversed.elementAt(1));
      patches.add(body);
      if (episode == 605 && failEarlier) return send({'error': 'failed'}, 409);
      if (body['watched'] == true) {
        logged.add(episode);
      } else {
        logged.remove(episode);
      }
      return send({'applied': true});
    }
    if (!available) return send({'message': 'Unavailable'}, 404);
    if (path.endsWith('/episode-messages')) {
      if (req.method == 'GET') {
        return send({
          'items': [preview]
        });
      }
      if (req.method == 'POST') {
        sent.add(body);
        if (body['threadId'] != null) replies.add(body);
        return send({'id': body['id'], 'threadId': 'thread'});
      }
    }
    if (path.endsWith('/episode-messages/thread')) {
      return send({
        ...preview,
        'earlier': [
          for (final id in [604, 605])
            if (!logged.contains(id)) {'id': id}
        ]
      });
    }
    if (path.endsWith('/episode-messages/thread/open') &&
        req.method == 'POST') {
      opens++;
      if (!logged.contains(606)) return send({'error': 'locked'}, 409);
      read = true;
      return send({
        'id': 'thread',
        'items': [
          for (final reply in replies.reversed)
            {
              'id': reply['id'],
              'mine': true,
              'text': reply['text'],
              'createdAt': revision
            },
          {'id': 'msg', 'mine': false, 'text': secret, 'createdAt': revision}
        ]
      });
    }
    return send({'error': path}, 400);
  }

  Future<void> start(WidgetTester t, {Widget? home, double scale = 1}) async {
    useApiFixture(MockClient(respond));
    final router = GoRouter(routes: [
      GoRoute(
          path: '/', builder: (_, __) => home ?? const EpisodeMessagesPage()),
      GoRoute(
          path: '/episode-messages/:id',
          builder: (_, state) =>
              EpisodeThreadPage(id: state.pathParameters['id']!))
    ]);
    addTearDown(auth.dispose);
    addTearDown(router.dispose);
    await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp.router(
            routerConfig: router,
            theme: AppTheme.darkTheme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!))));
    await t.pumpAndSettle();
  }
}

Future<void> episodeJourney(WidgetTester t, {double scale = 1}) async {
  final f = EpisodeFixture();
  await f.start(t, scale: scale);
  await press(t, 'Locked until you log it');
  expect(find.text('James left you a message'), findsOneWidget);
  expect(find.text('You haven’t started this show'), findsOneWidget);
  expect(find.text(secret), findsNothing);
  await press(t, 'Keep for later');
  await press(t, 'Locked until you log it');
  await press(t, 'Log episode 6');
  await press(t, 'Yesterday');
  await press(t, 'Mark as watched');
  expect(f.logged, [606]);
  final day = DateTime.parse(f.patches.single['watchedAt']).toLocal();
  final now = DateTime.now();
  expect(DateUtils.isSameDay(day, DateTime(now.year, now.month, now.day - 1)),
      isTrue);
  expect(find.text('Message unlocked'), findsOneWidget);
  expect(find.text('Watched yesterday'), findsOneWidget);
  expect(f.opens, 0);
  expect(find.text(secret), findsNothing);
  await press(t, 'Read message');
  expect(find.text(secret), findsOneWidget);
  expect(f.opens, 1);
  await t.enterText(find.byType(TextField), 'I had to rewind!');
  await t.pumpAndSettle();
  await t.tap(find.byTooltip('Send reply'));
  await t.pumpAndSettle();
  expect(f.replies.single, containsPair('threadId', 'thread'));
  expect(f.replies.single['friendId'], 'j');
  expect(f.replies.single['episodeId'], 606);
  expect(find.text('I had to rewind!'), findsOneWidget);
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pumpAndSettle();
  final edit = find.byTooltip('Edit watch');
  if (edit.evaluate().isEmpty) {
    await t.scrollUntilVisible(edit, 180,
        scrollable: find
            .descendant(
                of: find.byType(ListView), matching: find.byType(Scrollable))
            .first);
  }
  await t.ensureVisible(edit);
  await t.pumpAndSettle();
  await t.tap(edit);
  await t.pumpAndSettle();
  await press(t, 'Remove watch');
  expect(f.patches.last, {'watched': false, 'expectedUpdatedAt': revision});
  expect(f.logged, isEmpty);
  expect(find.text(secret), findsNothing);
  expect(find.text('I had to rewind!'), findsNothing);
  expect(find.text('Log episode 6'), findsOneWidget);
  await t.pumpWidget(const SizedBox.shrink());
}
