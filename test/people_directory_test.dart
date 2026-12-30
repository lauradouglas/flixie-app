import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/features/social/data/community_service.dart';
import 'package:flixie_app/features/social/data/people_cache.dart';
import 'package:flixie_app/features/social/presentation/widgets/people_directory.dart';

class _Service extends CommunityService {
  bool followed = true;
  @override
  Future<FollowingPage> followedPeople(String query, String? cursor) async =>
      const FollowingPage([FriendshipUser(id: 'a', username: 'Avery')]);
  @override
  Future<void> follow(String path, bool value, {bool list = false}) async {
    followed = value;
  }
}

void main() {
  testWidgets(
      'legacy stars stay private and inactive while search and unfollow work',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'starred-friends:me': ['b']
    });
    final requests = <String>[];
    ApiClient.useClientForTesting(MockClient((request) async {
      requests.add(request.url.path);
      return http.Response('{}', 403);
    }));
    addTearDown(() => ApiClient.useClientForTesting(null));
    final service = _Service();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: PeopleDirectory(
                    userId: 'me',
                    friends: const [
                      FriendshipUser(id: 'a', username: 'Avery'),
                      FriendshipUser(id: 'b', username: 'Bea')
                    ],
                    service: service)))));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Star Avery'), findsNothing);
    expect(find.byTooltip('Unstar Bea'), findsNothing);
    expect(find.text('Starred'), findsNothing);
    expect(tester.getTopLeft(find.text('Avery')).dy,
        lessThan(tester.getTopLeft(find.text('Bea')).dy));
    await tester.tap(find.text('Following'));
    await tester.pumpAndSettle();
    expect(find.text('@Avery · Friends'), findsOneWidget);
    expect(find.byTooltip('Star Avery'), findsNothing);
    await tester.tap(find.byTooltip('Following Avery'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unfollow'));
    await tester.pumpAndSettle();
    expect(service.followed, isFalse);
    await tester.tap(find.text('Friends 2'));
    await tester.pumpAndSettle();
    expect(find.text('Avery'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Bea');
    await tester.pumpAndSettle();
    expect(find.text('Avery'), findsNothing);
    expect(find.text('@Bea'), findsOneWidget);
    expect(requests.where((path) => path.contains('/star')), isEmpty);
  });
}
