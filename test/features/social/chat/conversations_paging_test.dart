import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/safety/safety_service.dart';
import 'package:flixie_app/features/social/data/chat_service.dart';
import 'package:flixie_app/features/social/data/live_chat_pages.dart';
import 'package:flixie_app/features/social/presentation/widgets/conversations_hub.dart';
import 'package:flixie_app/models/conversation.dart';
import '../../../support/api_fixture.dart';
import '../group_chat/fixture.dart';

void main() {
  testWidgets(
      'search pages through older chats, keeps blocks and drops the old account',
      (tester) async {
    SafetyService.reset();
    addTearDown(SafetyService.reset);
    useApiFixture(MockClient((_) async =>
        http.Response('[{"id":"blocked","username":"blocked"}]', 200)));
    final auth = ChatFixtureAuth();
    addTearDown(auth.dispose);
    final started = <String>[];
    final ended = <String>[];
    final older = <String>[];
    Stream<ChatPage<Conversation>> source(String user) {
      started.add(user);
      late final StreamController<ChatPage<Conversation>> stream;
      stream = StreamController(onCancel: () => ended.add(user));
      final first = List.generate(
          ChatService.conversationPageSize,
          (i) => Conversation(
              id: '$user-$i',
              name: 'Club $i',
              type: 'group',
              memberIds: [user]));
      stream.add(ChatPage(first, loadMore: () {
        older.add(user);
        stream.add(ChatPage([
          ...first,
          Conversation(
              id: 'older',
              name: 'Alien $user',
              type: 'group',
              memberIds: [user]),
          Conversation(
              id: 'hidden',
              name: 'Alien blocked',
              type: 'dm',
              memberIds: [user, 'blocked'])
        ]));
      }));
      addTearDown(stream.close);
      return stream.stream;
    }

    expect(ChatService.conversationPageSize, 30);
    await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
            home: Scaffold(body: ConversationsHub(stream: source)))));
    await tester.pumpAndSettle();
    expect(find.text('Club 0'), findsOneWidget);
    expect(find.text('Club 29', skipOffstage: false), findsNothing);
    expect(older, isEmpty);
    await tester.enterText(find.byType(TextField), 'Alien');
    await tester.pumpAndSettle();
    expect(older, ['viewer']);
    expect(find.text('Alien viewer'), findsOneWidget);
    expect(find.text('Alien blocked'), findsNothing);
    auth.change('new');
    await tester.pumpAndSettle();
    expect(ended, ['viewer']);
    expect(started, ['viewer', 'new']);
    expect(find.text('Alien viewer'), findsNothing);
    expect(find.text('Alien new'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    expect(ended, started);
  });
}
