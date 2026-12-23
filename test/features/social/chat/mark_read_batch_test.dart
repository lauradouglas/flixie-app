import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/features/social/data/chat_unread_controller.dart';
import '../../../support/api_fixture.dart';

void main() {
  Future<ChatUnreadController> controllerWith(int count) async {
    final updates = StreamController<Map<String, int>>();
    final controller = ChatUnreadController(unreadCounts: (_) => updates.stream)
      ..syncUser('viewer');
    addTearDown(updates.close);
    addTearDown(controller.dispose);
    updates.add({for (var i = 0; i < count; i++) 'c$i': 1});
    await Future<void>.delayed(Duration.zero);
    return controller;
  }

  test(
      '62 chats take three requests, failures are counted and live badges stay authoritative',
      () async {
    final calls = <List<String>>[];
    useApiFixture(MockClient((request) async {
      expect(request.method, 'PATCH');
      expect(request.url.path, '/conversations/read-batch');
      final body = jsonDecode(request.body) as Map;
      expect(body['userId'], 'viewer');
      final ids = List<String>.from(body['conversationIds']);
      calls.add(ids);
      return http.Response(
          jsonEncode({
            'failedIds': [ids.first]
          }),
          200);
    }));
    final controller = await controllerWith(62);
    expect(await controller.markAllRead(), 3);
    expect(calls.map((c) => c.length), [30, 30, 2]);
    expect(calls.expand((c) => c), List.generate(62, (i) => 'c$i'));
    expect(controller.total, 62);
  });

  test(
      'old server is detected once, then individual reads retain the existing failure reporting',
      () async {
    final calls = <String>[];
    useApiFixture(MockClient((request) async {
      calls.add(request.url.path);
      if (calls.length == 1) return http.Response('Not Found', 404);
      return http.Response('{}', calls.length == 2 ? 503 : 200);
    }));
    final controller = await controllerWith(3);
    expect(await controller.markAllRead(), 1);
    expect(calls, [
      '/conversations/read-batch',
      for (var i = 0; i < 3; i++) '/conversations/c$i/read'
    ]);
  });

  test(
      'an ambiguous batch failure is never replayed and changing account stops later batches',
      () async {
    var calls = 0;
    final gate = Completer<http.Response>();
    useApiFixture(MockClient((request) async {
      calls++;
      if (calls == 1) return http.Response('{}', 503);
      return gate.future;
    }));
    final controller = await controllerWith(62);
    final result = controller.markAllRead();
    await Future<void>.delayed(Duration.zero);
    expect(calls, 2);
    controller.syncUser(null);
    gate.complete(http.Response('{"failedIds":[]}', 200));
    expect(await result, 30);
    expect(calls, 2);
    expect(controller.total, 0);
    expect(controller.markingAllRead, isFalse);
  });
}
