import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/models/user.dart';
import 'support/watchlist_auth.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_request_sheet.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'support/api_fixture.dart';

class FixtureAuth extends TestAuth {
  @override
  User get dbUser => const User(
      id: 'fixture-viewer',
      username: 'Fixture',
      email: '',
      iconColorId: 0,
      darkMode: true,
      completedSetup: true);
}

Future<void> mountSheet(WidgetTester tester, {String? initialFriendId}) async {
  await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>(
      create: (_) => FixtureAuth(),
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
            body: MovieWatchRequestSheet(
          movieId: null,
          movieTitle: null,
          requesterId: 'fixture-viewer',
          friends: const [],
          initialFriendId: initialFriendId,
          onSuccess: () {},
          onError: () {},
        )),
      )));
  await tester.pump();
  if (initialFriendId == null) {
    await tester.tap(find.text('Let’s plan a night'));
    await tester.pump();
  }
}

http.Response friendsResponse() => http.Response(
    jsonEncode({
      'friendships': [
        {
          'id': 'fixture-edge',
          'friend': {
            'id': 'fixture-robin',
            'username': 'robin',
            'profileBadges': ['FOUNDER']
          },
        }
      ],
      'pendingFriends': [],
      'requestedFriends': [],
    }),
    200);

void main() {
  testWidgets(
      'uncached friends load and can be selected without leaving creation',
      (tester) async {
    final response = Completer<http.Response>();
    useApiFixture(MockClient((request) async {
      if (request.url.path == '/friends/fixture-viewer') return response.future;
      return http.Response(
          request.url.path.endsWith('/watch-providers')
              ? '{"watchProviders":[]}'
              : '[]',
          200);
    }));
    await mountSheet(tester);
    expect(
        find.text('Add some friends to plan a watch together'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    response.complete(friendsResponse());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Just me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    expect(find.text('robin'), findsOneWidget);
    final avatar = tester
        .widgetList<ProfileAvatarView>(find.byType(ProfileAvatarView))
        .singleWhere((a) => a.profileBadges.contains('FOUNDER'));
    expect(avatar.profileBadges, ['FOUNDER']);
    await tester.tap(find.text('robin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('robin'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Search friends'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'friend loading failure offers retry instead of claiming no friends',
      (tester) async {
    var attempts = 0;
    useApiFixture(MockClient((request) async {
      if (request.url.path == '/friends/fixture-viewer') {
        attempts++;
        if (attempts == 1) {
          return http.Response('{"message":"Unavailable"}', 400);
        }
        return friendsResponse();
      }
      return http.Response(
          request.url.path.endsWith('/watch-providers')
              ? '{"watchProviders":[]}'
              : '[]',
          200);
    }));
    await mountSheet(tester);
    await tester.pumpAndSettle();
    expect(
        find.text('Add some friends to plan a watch together'), findsNothing);
    await tester.ensureVisible(find.text('Retry people'));
    await tester.tap(find.text('Retry people'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Just me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    expect(find.text('robin'), findsOneWidget);
    expect(find.text('Retry people'), findsNothing);
    expect(attempts, 2);
  });

  testWidgets('initial friend is selected after an uncached load',
      (tester) async {
    useApiFixture(MockClient((request) async =>
        request.url.path == '/friends/fixture-viewer'
            ? friendsResponse()
            : http.Response(
                request.url.path.endsWith('/watch-providers')
                    ? '{"watchProviders":[]}'
                    : '[]',
                200)));
    await mountSheet(tester, initialFriendId: 'fixture-robin');
    await tester.pumpAndSettle();
    expect(find.text('robin'), findsOneWidget);
    expect(find.text('One shared plan'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Search friends'), findsNothing);
  });
}
