import 'package:flixie_app/models/user.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/features/movies/presentation/controllers/movie_lists_controller.dart';
import 'package:flixie_app/features/movies/presentation/pages/movie_lists_screen.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_lists/movie_list_editor.dart';
import 'package:flixie_app/models/movie_list.dart';
import '../../../support/watchlist_auth.dart';
import '../../../support/api_fixture.dart';

Future<void> openEditor(WidgetTester tester, String scope,
    {TestAuth? suppliedAuth,
    List<MovieListCollaborator>? collaborators}) async {
  final auth = suppliedAuth ?? TestAuth();
  addTearDown(auth.dispose);
  await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider(
            create: (_) => MovieListsProvider(userId: 'viewer')),
      ],
      child: MaterialApp(
          home: Builder(
              builder: (context) => Scaffold(
                  body: TextButton(
                      onPressed: () => showMovieListEditor(context,
                          listId: 'existing',
                          initialName: 'Alien nights',
                          initialScope: scope,
                          initialGroupId:
                              scope == ListScope.group ? 'group-1' : null,
                          initialCollaborators: collaborators ??
                              (scope == ListScope.friends
                                  ? const [
                                      MovieListCollaborator(
                                          id: 'old', username: 'OldFriend')
                                    ]
                                  : const [])),
                      child: const Text('Edit fixture')))))));
  await tester.tap(find.text('Edit fixture'));
  await tester.pumpAndSettle();
}

class SwitchingAuth extends TestAuth {
  String identity = 'viewer';
  @override
  User get dbUser => super.dbUser.copyWith(id: identity);
}

http.Response friendsResponse(Iterable<String> ids) => http.Response(
    jsonEncode({
      'friendships': [
        for (final id in ids)
          {
            'id': id,
            'friend': {'id': id, 'username': id}
          }
      ],
      'pendingFriends': [],
      'requestedFriends': []
    }),
    200);

Future<void> toggleFriend(WidgetTester tester, String id) async {
  final pill = find.text('@$id');
  await tester.ensureVisible(pill);
  await tester.tap(pill);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('editing again from Your lists waits for the saved selection',
      (tester) async {
    final auth = TestAuth();
    addTearDown(auth.dispose);
    final refresh = Completer<http.Response>();
    var reads = 0;
    final writes = <String>[];
    http.Response overview(String id) => http.Response(
        '[{"id":"existing","name":"Alien","userId":"viewer","scope":"FRIENDS",'
        '"collaborators":[{"id":"$id","username":"$id"}]}]',
        200);
    useApiFixture(MockClient((request) async {
      if (request.url.path.contains('/friends/')) {
        return friendsResponse(['old', 'new']);
      }
      if (request.method == 'GET') {
        if (++reads == 1) return overview('old');
        return refresh.future;
      }
      writes.add(request.method);
      return http.Response(
          '{"id":"existing","sharingNotificationsHandled":true}', 200);
    }));
    await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
            theme: AppTheme.darkTheme, home: const MovieListsScreen())));
    await tester.pumpAndSettle();
    Future<void> edit() async {
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
    }

    await edit();
    await toggleFriend(tester, 'old');
    await toggleFriend(tester, 'new');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await edit();
    expect(find.text('Edit list'), findsNothing);
    refresh.complete(overview('new'));
    await tester.pumpAndSettle();
    expect(find.text('Edit list'), findsOneWidget);
    bool selected(String name) => tester
        .widget<FlixiePill>(find.widgetWithText(FlixiePill, '@$name'))
        .selected;
    expect(selected('new'), isTrue);
    expect(selected('old'), isFalse);
    expect(writes, ['PATCH']);
    expect(reads, 2);
  });

  testWidgets(
      'one confirmed edit changes access even when the overview is slow and fails',
      (tester) async {
    final refresh = Completer<http.Response>();
    final writes = <String>[];
    var reads = 0;
    Map<String, dynamic>? saved;
    useApiFixture(MockClient((request) async {
      if (request.url.path.contains('/friends/')) {
        return friendsResponse(['old', 'new']);
      }
      if (request.method == 'GET') {
        reads++;
        return refresh.future;
      }
      writes.add(request.method);
      saved = jsonDecode(request.body);
      return http.Response(
          '{"id":"existing","sharingNotificationsHandled":true}', 200);
    }));
    await openEditor(tester, ListScope.friends);
    await toggleFriend(tester, 'old');
    await toggleFriend(tester, 'new');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Edit list'), findsNothing);
    expect(writes, ['PATCH']);
    expect(saved?['collaboratorIds'], ['new']);
    expect(reads, 1);
    refresh.complete(http.Response('{"error":"Offline"}', 400));
    await tester.pumpAndSettle();
    final provider =
        tester.element(find.text('Edit fixture')).read<MovieListsProvider>();
    expect(provider.error, isNotNull);
    expect(find.textContaining('Couldn’t save'), findsNothing);
    expect(writes, ['PATCH']);
  });

  testWidgets('an unconfirmed edit keeps the draft for one safe retry',
      (tester) async {
    final writes = <String>[];
    final selections = <Object?>[];
    useApiFixture(MockClient((request) async {
      if (request.url.path.contains('/friends/')) {
        return friendsResponse(['old', 'new']);
      }
      if (request.method == 'GET') return http.Response('[]', 200);
      writes.add(request.method);
      selections.add(jsonDecode(request.body)['collaboratorIds']);
      if (writes.length == 1) {
        return http.Response('{"error":"Unavailable"}', 503);
      }
      return http.Response(
          '{"id":"existing","sharingNotificationsHandled":true}', 200);
    }));
    await openEditor(tester, ListScope.friends);
    await toggleFriend(tester, 'new');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Couldn’t confirm'), findsOneWidget);
    expect(writes, ['PATCH']);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(writes, ['PATCH', 'PATCH']);
    expect(selections, [
      ['old', 'new'],
      ['old', 'new']
    ]);
    expect(find.text('Edit list'), findsNothing);
  });

  testWidgets(
      'a full friend list allows a replacement without ever submitting 51 people',
      (tester) async {
    final ids = List.generate(51, (i) => 'fan$i');
    final writes = <List<dynamic>>[];
    useApiFixture(MockClient((request) async {
      if (request.url.path.contains('/friends/')) return friendsResponse(ids);
      if (request.method == 'GET') return http.Response('[]', 200);
      writes.add(jsonDecode(request.body)['collaboratorIds']);
      return http.Response(
          '{"id":"existing","sharingNotificationsHandled":true}', 200);
    }));
    await openEditor(tester, ListScope.friends, collaborators: [
      for (final id in ids.take(50)) MovieListCollaborator(id: id, username: id)
    ]);
    expect(find.textContaining('up to 50 friends'), findsOneWidget);
    await toggleFriend(tester, 'fan50');
    await toggleFriend(tester, 'fan0');
    expect(find.textContaining('up to 50 friends'), findsNothing);
    await toggleFriend(tester, 'fan50');
    expect(find.textContaining('up to 50 friends'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(writes.single, ids.skip(1).toList());
  });

  testWidgets('group edit keeps membership locked and prevents duplicate saves',
      (tester) async {
    var reads = 0, writes = 0;
    final pending = Completer<http.Response>();
    useApiFixture(MockClient((request) async {
      if (request.url.path.contains('/friends/') ||
          request.url.path.contains('/groups/user/')) {
        reads++;
        throw StateError('Unexpected relationship read');
      }
      if (request.method == 'PATCH') {
        writes++;
        final data = jsonDecode(request.body);
        expect(data['scope'], 'GROUP');
        expect(data['groupId'], 'group-1');
        return pending.future;
      }
      return http.Response('[]', 200);
    }));
    await openEditor(tester, ListScope.group);
    expect(reads, 0);
    final dropdown = tester.widget<DropdownButtonFormField<String>>(
        find.byType(DropdownButtonFormField<String>));
    expect(dropdown.onChanged, isNull);
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(writes, 1);
    expect(find.text('Saving…'), findsOneWidget);
    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNull);
    pending.complete(http.Response('{}', 200));
    await tester.pumpAndSettle();
    expect(find.text('Edit fixture'), findsOneWidget);
  });
  testWidgets('legacy API saves collaborator additions and removals',
      (tester) async {
    final changes = <String>[];
    var overviewReads = 0;
    useApiFixture(MockClient((request) async {
      if (request.url.path.contains('/friends/')) {
        return http.Response(
            jsonEncode({
              'friendships': [
                for (final id in ['old', 'new'])
                  {
                    'id': id,
                    'friend': {'id': id, 'username': id}
                  }
              ],
              'pendingFriends': [],
              'requestedFriends': []
            }),
            200);
      }
      if (request.method == 'GET' && request.url.path.endsWith('/lists')) {
        overviewReads++;
      }
      if (request.method == 'PATCH') {
        expect(jsonDecode(request.body)['collaboratorIds'], ['new']);
        return http.Response('{}', 200);
      }
      if (request.method == 'POST') {
        changes.add('add:${jsonDecode(request.body)['collaboratorId']}');
        return http.Response('{}', 200);
      }
      if (request.method == 'DELETE') {
        changes.add('remove:${request.url.path.split('/').last}');
        return http.Response('{}', 200);
      }
      return http.Response('[]', 200);
    }));
    await openEditor(tester, ListScope.friends);
    for (final label in ['@old', '@new']) {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(changes, ['add:new', 'remove:old']);
    expect(overviewReads, 1);
    expect(find.text('Edit fixture'), findsOneWidget);
  });
  testWidgets(
      'legacy API edits limit concurrency and retry only unfinished shares',
      (tester) async {
    final gate = Completer<void>();
    final added = <String>[];
    var overviewReads = 0;
    const ids = ['one', 'two', 'three', 'four', 'five'];
    useApiFixture(MockClient((request) async {
      if (request.url.path.contains('/friends/')) {
        return http.Response(
            jsonEncode({
              'friendships': [
                for (final id in ['old', ...ids])
                  {
                    'id': id,
                    'friend': {'id': id, 'username': id}
                  }
              ],
              'pendingFriends': [],
              'requestedFriends': []
            }),
            200);
      }
      if (request.method == 'GET' && request.url.path.endsWith('/lists')) {
        overviewReads++;
      }
      if (request.method == 'PATCH') return http.Response('{}', 200);
      if (request.method == 'POST') {
        final id = jsonDecode(request.body)['collaboratorId'] as String;
        added.add(id);
        await gate.future;
        if (id == 'two' && added.where((value) => value == id).length == 1) {
          return http.Response('{}', 400);
        }
        return http.Response('{}', 200);
      }
      return http.Response('[]', 200);
    }));
    await openEditor(tester, ListScope.friends);
    for (final id in ids) {
      await tester.ensureVisible(find.text('@$id'));
      await tester.tap(find.text('@$id'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(added, ids.take(4));
    gate.complete();
    await tester.pumpAndSettle();
    expect(
        find.textContaining('Couldn’t save all list changes'), findsOneWidget);
    expect(added, ids.take(4));
    expect(overviewReads, 0);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(added, [...ids.take(4), 'two', 'five']);
    expect(overviewReads, 1);
    expect(find.text('Edit fixture'), findsOneWidget);
  });

  testWidgets('account switch during edit blocks collaborator follow-up writes',
      (tester) async {
    final auth = SwitchingAuth();
    final patch = Completer<http.Response>();
    var writes = 0, members = 0;
    useApiFixture(MockClient((request) async {
      if (request.url.path.contains('/friends/')) {
        return http.Response(
            '{"friendships":[{"id":"old","friend":{"id":"old","username":"old"}},{"id":"new","friend":{"id":"new","username":"new"}}],"pendingFriends":[],"requestedFriends":[]}',
            200);
      }
      if (request.method == 'PATCH') {
        writes++;
        return patch.future;
      }
      if (request.method != 'GET') {
        members++;
        return http.Response('{}', 200);
      }
      return http.Response('[]', 200);
    }));
    await openEditor(tester, ListScope.friends, suppliedAuth: auth);
    await tester.ensureVisible(find.text('@new'));
    await tester.tap(find.text('@new'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(writes, 1);
    auth.identity = 'another-fixture';
    auth.notifyOnly();
    patch.complete(http.Response('{}', 200));
    await tester.pumpAndSettle();
    expect(members, 0);
    expect(find.text('Edit list'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets(
      'personal edit loads groups only when selected and saves chosen group',
      (tester) async {
    var groupReads = 0;
    Map<String, dynamic>? saved;
    useApiFixture(MockClient((request) async {
      if (request.url.path.contains('/groups/user/')) {
        groupReads++;
        return http.Response(
            '[{"id":"group-1","name":"Odyssey friends","ownerId":"viewer"}]',
            200);
      }
      if (request.url.path.contains('/friends/')) {
        throw StateError('Unneeded friends read');
      }
      if (request.method == 'PATCH') {
        saved = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response('{}', 200);
      }
      return http.Response('[]', 200);
    }));
    await openEditor(tester, ListScope.personal);
    expect(groupReads, 0);
    await tester.ensureVisible(find.text('Just me'));
    await tester.tap(find.text('Just me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('With a group').last);
    await tester.pumpAndSettle();
    expect(groupReads, 1);
    await tester.ensureVisible(find.text('Choose group'));
    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Odyssey friends').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved!['scope'], 'GROUP');
    expect(saved!['groupId'], 'group-1');
  });
}
