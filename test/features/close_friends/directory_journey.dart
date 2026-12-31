import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:flixie_app/features/social/presentation/widgets/people_directory.dart';
import 'package:flixie_app/models/friendship.dart';
import 'recommendations_journey.dart';

class DirectoryFixture extends SuggestionsFixture {
  final requests = <String>[];
  String? fail;
  final friends = [
    FriendshipUser.fromJson(sophie),
    FriendshipUser.fromJson(james),
    FriendshipUser.fromJson(priya),
    const FriendshipUser(id: 'a', username: 'alexreels', firstName: 'Alex'),
    const FriendshipUser(id: 'm', username: 'samatthesea', firstName: 'Sam'),
  ];
  Widget get directory => Scaffold(
      body: SafeArea(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: PeopleDirectory(userId: 'viewer', friends: friends))));

  @override
  Future<http.Response> respond(http.Request request) async {
    if (request.url.path.endsWith('/search')) {
      return http.Response(
          jsonEncode({
            'results': [
              {
                'id': 95396,
                'mediaType': 'tv',
                'name': 'Severance',
                'firstAirDate': '2022-01-01'
              }
            ]
          }),
          200);
    }
    if (request.url.path.endsWith('/close-friends/requests') &&
        request.method == 'POST') {
      final body = jsonDecode(request.body) as Map;
      if (body.containsKey('recommendation')) return super.respond(request);
      final id = body['friendId'] as String;
      requests.add(id);
      if (fail == id) return http.Response('{"error":"Unavailable"}', 400);
      return http.Response(
          jsonEncode({'id': 'req-$id', 'status': 'pending'}), 200);
    }
    return super.respond(request);
  }
}

Future<void> selectInvite(WidgetTester t, String id) async {
  final row = find.byKey(ValueKey('invite-option-$id'));
  await t.ensureVisible(row);
  await t.pumpAndSettle();
  await t.tap(row);
  await t.pumpAndSettle();
}

Future<void> directoryJourney(WidgetTester t) async {
  final data = DirectoryFixture();
  await data.open(t, page: data.directory);
  expect(find.text('Sophie'), findsOneWidget);
  expect(find.text('@sophiesays'), findsNothing);
  await press(t, 'Invite');
  expect(find.text('Include a recommendation'), findsOneWidget);
  expect(find.textContaining('Watchlist matching starts'), findsOneWidget);
  expect(data.requests, isEmpty);
  await press(t, 'Send invite');
  expect(data.requests, ['a']);
  expect(find.text('Sent'), findsOneWidget);
  await t.pump(const Duration(seconds: 6));
  await t.pumpAndSettle();
  await press(t, 'Add');
  expect(find.byKey(const ValueKey('invite-option-a')), findsNothing);
  expect(find.byKey(const ValueKey('invite-option-s')), findsNothing);
  await selectInvite(t, 'p');
  await selectInvite(t, 'm');
  expect(data.requests, ['a']);
  await press(t, 'Send 2 invites');
  expect(data.requests, unorderedEquals(['a', 'p', 'm']));
  expect(find.text('Sent'), findsNWidgets(3));
  expect(find.text('Add Close Friends'), findsNothing);
  expect(t.takeException(), isNull);
  await t.pump(const Duration(seconds: 6));
  await t.pumpAndSettle();
}
