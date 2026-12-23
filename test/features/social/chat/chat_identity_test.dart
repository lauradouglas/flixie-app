import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/social/data/chat_service.dart';
import '../../../support/api_fixture.dart';

void main() {
  setUp(() => ApiClient.setToken('fixture'));
  tearDown(() => ApiClient.setToken(null));
  test(
      'one identity sync per login including concurrent reads and token renewal',
      () async {
    var calls = 0;
    useApiFixture(MockClient((request) async {
      expect(request.url.path, '/users/me/chat-identity');
      calls++;
      return http.Response('{"ready":true}', 200);
    }));
    await Future.wait(List.generate(10, (_) => ChatService.ensureIdentity()));
    ApiClient.setToken('refreshed');
    await ChatService.ensureIdentity();
    expect(calls, 1);
    ApiClient.setToken(null);
    ApiClient.setToken('second');
    await ChatService.ensureIdentity();
    expect(calls, 2);
  });

  test(
      'failed identity is retryable and a late failure cannot evict the new session',
      () async {
    var calls = 0;
    final pending = Completer<http.Response>();
    useApiFixture(MockClient((request) async {
      calls++;
      if (calls == 1) return http.Response('{}', 503);
      if (calls == 2) return pending.future;
      return http.Response('{"ready":true}', 200);
    }));
    await expectLater(
        ChatService.ensureIdentity(), throwsA(isA<ApiException>()));
    final previous =
        expectLater(ChatService.ensureIdentity(), throwsStateError);
    ApiClient.setToken(null);
    ApiClient.setToken('second');
    await ChatService.ensureIdentity();
    pending.complete(http.Response('{"ready":true}', 200));
    await previous;
    await ChatService.ensureIdentity();
    expect(calls, 3);
  });
}
