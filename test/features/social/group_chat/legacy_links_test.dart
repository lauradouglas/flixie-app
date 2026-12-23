import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/safety/safety_service.dart';
import 'package:flixie_app/features/social/presentation/widgets/chat_tab.dart';
import 'package:flixie_app/models/conversation.dart';
import 'package:flixie_app/models/group_watch_request.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import '../../../support/api_fixture.dart';
import 'fixture.dart';

class _LegacyChat extends ChatFixture {
  final lookups = <List<String>>[];
  @override
  Future<List<GroupWatchRequest>> requests(String id, String user) async => [
        GroupWatchRequest.fromJson({'id': 'pg-1', 'movieTitle': 'Alien'}),
        GroupWatchRequest.fromJson({'id': 'pg-2', 'movieTitle': 'The Odyssey'}),
      ];

  @override
  Future<Map<String, String>> legacyPlanIds(
      String id, List<String> messages) async {
    lookups.add(messages);
    return {'old': 'pg-2'};
  }
}

void main() {
  testWidgets(
      'group chat looks up only unresolved legacy cards once, preserving joined titles',
      (tester) async {
    SafetyService.reset();
    addTearDown(SafetyService.reset);
    useApiFixture(MockClient((_) async => http.Response('[]', 200)));
    final auth = ChatFixtureAuth();
    final data = _LegacyChat();
    addTearDown(data.close);
    addTearDown(auth.dispose);
    await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
            home:
                Scaffold(body: GroupChatTab(groupId: 'club', service: data)))));
    await tester.pumpAndSettle();
    expect(data.lookups, isEmpty);
    final window = [
      ChatMessage(
          id: 'old',
          senderId: 'friend',
          text: '',
          createdAt: DateTime(2026, 12, 11),
          type: 'watch_request',
          watchRequestId: 'firestore-id'),
      ChatMessage(
          id: 'new',
          senderId: 'friend',
          text: '',
          createdAt: DateTime(2026, 12, 10),
          type: 'watch_request',
          watchRequestId: 'pg-1')
    ];
    data.channels.single
      ..add(window)
      ..add(window);
    await tester.pumpAndSettle();
    expect(data.lookups, [
      ['old']
    ]);
    expect(find.text('The Odyssey'), findsOneWidget);
    expect(find.text('Alien'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
