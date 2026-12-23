import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/features/social/presentation/controllers/direct_chat_plans.dart';
import 'package:flixie_app/features/social/presentation/controllers/chat_message_history.dart';
import 'package:flixie_app/models/conversation.dart';
import '../../../support/api_fixture.dart';

ChatMessage card(int i, {bool direct = true}) => ChatMessage(
    id: 'm$i',
    senderId: 'friend',
    text: 'Alien',
    createdAt: DateTime(2026, 1, 1, 0, i),
    type: 'watch_request',
    watchRequestId: direct ? 'p$i' : null,
    watchRequestPayload: direct
        ? {
            'metadata': {'requestType': 'MOVIE'}
          }
        : null);

void main() {
  test(
      'repeated live windows and older pages fetch 12 plans once with four active at most',
      () async {
    final calls = <String>[];
    var concurrent = 0;
    var peak = 0;
    final gate = Completer<void>();
    useApiFixture(MockClient((request) async {
      expect(request.url.path, matches(r'^/watch-requests/p[0-9]+/state$'));
      expect(request.url.queryParameters['userId'], 'viewer');
      final id = request.url.pathSegments[1];
      calls.add(id);
      concurrent++;
      if (peak < concurrent) peak = concurrent;
      await gate.future;
      concurrent--;
      return http.Response(
          jsonEncode({
            'request': {'id': id, 'movieTitle': 'Alien'}
          }),
          200);
    }));
    final plans = DirectChatPlans('chat', 'viewer');
    final live = StreamController<List<ChatMessage>>();
    final history = ChatMessageHistory(
        live: live.stream,
        pageSize: 6,
        loadPage: (_) async => List.generate(6, card),
        onMessages: plans.observe);
    addTearDown(live.close);
    addTearDown(plans.dispose);
    addTearDown(history.dispose);
    final window = List.generate(6, (i) => card(i + 6));
    live
      ..add(window)
      ..add(window);
    await Future<void>.delayed(Duration.zero);
    await history.loadOlder();
    expect(calls, hasLength(4));
    gate.complete();
    await plans.observe(history.messages);
    await plans.observe(history.messages.reversed);
    expect(peak, 4);
    expect(calls, unorderedEquals(List.generate(12, (i) => 'p$i')));
    expect(plans.planFor(card(8))?.movieTitle, 'Alien');
    await plans.refresh('p8');
    expect(calls, hasLength(13));
    expect(calls.last, 'p8');
  });

  test(
      'legacy links and aliases share a lookup, failed direct cards retry independently',
      () async {
    var legacy = 0;
    var direct = 0;
    useApiFixture(MockClient((request) async {
      if (request.url.path == '/conversations/chat/watch-requests') {
        legacy++;
        return http.Response(
            '[{"id":"old","linkedMessageId":"m1","pgGroupRequestId":"pg"}]',
            200);
      }
      direct++;
      if (direct == 1) return http.Response('{}', 503);
      return http.Response('{"request":{"id":"p2"}}', 200);
    }));
    final plans = DirectChatPlans('chat', 'viewer');
    addTearDown(plans.dispose);
    final old = card(1, direct: false);
    await plans.observe([old, card(2)]);
    expect(plans.planFor(old)?.databaseRequestId, 'pg');
    expect(plans.idFor(old), 'old');
    expect(plans.planFor(card(2)), isNull);
    expect(plans.isDirect('p2'), isTrue);
    await plans.observe([old, card(2), card(3, direct: false)]);
    expect(plans.planFor(card(2))?.id, 'p2');
    expect(legacy, 1);
    expect(direct, 2);
  });

  test('leaving the chat drops queued lookups and late results', () async {
    final gate = Completer<void>();
    var calls = 0;
    useApiFixture(MockClient((request) async {
      calls++;
      await gate.future;
      return http.Response('{"request":{"id":"p0"}}', 200);
    }));
    final plans = DirectChatPlans('chat', 'viewer');
    final done = plans.observe(List.generate(12, card));
    plans.dispose();
    gate.complete();
    await done;
    expect(calls, 4);
    expect(plans.planFor(card(0)), isNull);
  });
}
