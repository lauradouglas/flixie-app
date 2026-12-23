import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flixie_app/features/social/presentation/controllers/chat_message_history.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/social/data/chat_unread_controller.dart';
import 'package:flixie_app/features/social/presentation/widgets/chat_read_observer.dart';
import 'package:flixie_app/models/conversation.dart';
import '../../../support/api_fixture.dart';
import '../group_chat/fixture.dart';

void main() {
  testWidgets(
      'incoming messages stay unread while browsing history, then acknowledge at latest',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final chats = StreamController<List<Conversation>>();
    final counts = StreamController<int>();
    final auth = ChatFixtureAuth();
    final history = ChatMessageHistory(
        live: const Stream.empty(), loadPage: (_) async => [])
      ..holdLive = true;
    addTearDown(history.dispose);
    var acknowledgements = 0;
    final unread = ChatUnreadController(
        conversations: (_) => chats.stream, counts: (_, __) => counts.stream);
    useApiFixture(MockClient((request) async {
      expect(request.method, 'PATCH');
      expect(request.url.path, '/conversations/chat/read');
      acknowledgements++;
      counts.add(0);
      return http.Response('{}', 200);
    }));
    unread.syncUser('viewer');
    chats.add(const [
      Conversation(id: 'chat', type: 'dm', memberIds: ['viewer'])
    ]);
    await tester.pump();
    counts.add(3);
    await tester.pump();
    await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<ChatUnreadController>.value(value: unread),
        ],
        child: MaterialApp(
            home: Scaffold(
                body: ListenableBuilder(
                    listenable: history,
                    builder: (_, __) => ChatReadObserver(
                        conversationId: 'chat',
                        canMarkRead: () => history.isAtLatest,
                        child: const Text('History')))))));
    await tester.pump(const Duration(seconds: 2));
    expect(acknowledgements, 0);
    expect(unread.total, 3);
    expect(
        tester
            .element(find.byType(ChatReadObserver))
            .read<ChatUnreadController?>(),
        same(unread));
    history.holdLive = false;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(acknowledgements, 1);
    expect(unread.total, 0);
    await tester.pumpWidget(const SizedBox());
    unread.dispose();
    auth.dispose();
    addTearDown(chats.close);
    addTearDown(counts.close);
  });

  testWidgets(
      'unread changes wake a visible chat, failures back off and pause offscreen',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final counts = StreamController<Map<String, int>>();
    final auth = ChatFixtureAuth();
    final unread = ChatUnreadController(unreadCounts: (_) => counts.stream)
      ..syncUser('viewer');
    addTearDown(counts.close);
    addTearDown(unread.dispose);
    addTearDown(auth.dispose);
    var calls = 0;
    useApiFixture(MockClient((request) async {
      calls++;
      return http.Response('{}', calls < 4 ? 503 : 200);
    }));
    Widget chat(bool active) => MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<ChatUnreadController>.value(value: unread),
            ],
            child: MaterialApp(
                home: ChatReadObserver(
                    conversationId: 'chat',
                    active: active,
                    child: const SizedBox())));
    Future<void> tick([int seconds = 0]) async {
      await tester.pump(Duration(seconds: seconds));
      await tester.pump();
    }

    await tester.pumpWidget(chat(false));
    counts.add({'chat': 3});
    await tick(60);
    expect(calls, 0);
    await tester.pumpWidget(chat(true));
    await tick();
    expect(calls, 1);
    await tick(1);
    expect(calls, 2);
    await tick(1);
    expect(calls, 2);
    await tick(1);
    expect(calls, 3);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tick(60);
    expect(calls, 3);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tick();
    expect(calls, 4);
    await tick(60);
    expect(calls, 4);
    counts.add({'chat': 4});
    await tick();
    expect(calls, 5);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an arrival during a pending read waits for the visible route',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final counts = StreamController<Map<String, int>>();
    final auth = ChatFixtureAuth();
    final unread = ChatUnreadController(unreadCounts: (_) => counts.stream)
      ..syncUser('viewer');
    addTearDown(counts.close);
    addTearDown(unread.dispose);
    addTearDown(auth.dispose);
    final pending = Completer<http.Response>();
    var calls = 0;
    useApiFixture(MockClient((_) async {
      calls++;
      if (calls == 1) return pending.future;
      return http.Response('{}', 200);
    }));
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<ChatUnreadController>.value(value: unread),
        ],
        child: MaterialApp(
            navigatorKey: navigator,
            home: const ChatReadObserver(
                conversationId: 'chat', child: SizedBox()))));
    counts.add({'chat': 1});
    await tester.pumpAndSettle();
    expect(calls, 1);
    counts.add({'chat': 2});
    await tester.pumpAndSettle();
    expect(calls, 1);
    navigator.currentState!
        .push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await tester.pumpAndSettle();
    pending.complete(http.Response('{}', 200));
    await tester.pumpAndSettle();
    expect(calls, 1);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(calls, 2);
    await tester.pumpWidget(const SizedBox());
  });
}
