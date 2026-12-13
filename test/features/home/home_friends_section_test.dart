import 'dart:async';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/profile/presentation/widgets/activity_tile.dart';
import '../../support/film_guidance_fixture.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/core/safety/safety_service.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_friends_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_community_preview.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/recommendations/models/endorsement_changes.dart';
import 'package:flixie_app/models/activity_list_item.dart';

ActivityListItem item(String owner, {bool removed = false}) => ActivityListItem(
    id: 'post-$owner',
    userId: owner,
    username: owner,
    firstName: owner,
    lastName: '',
    removed: removed,
    createdAt: '2026-11-12T12:00:00Z',
    updatedAt: '2026-11-12T12:00:00Z',
    type: ActivityListType.movieWatched,
    movieId: 348,
    mediaTitle: 'Alien',
    notes: 'Secret spoiler note',
    profileBadges: const ['EARLY_ADOPTER']);
void main() {
  testWidgets('safety changes can filter a loaded immutable friend preview',
      (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: HomeFriendsSection(
                userId: 'viewer', load: (_) async => [item('Robin')]))));
    await t.pumpAndSettle();
    SafetyService.reset();
    await t.pump();
    expect(find.text('Robin'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
  tearDown(SafetyService.reset);
  testWidgets(
      'friend preview preserves borders, hides notes, deduplicates and bounds results',
      (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: HomeFriendsSection(
                    userId: 'casey',
                    load: (_) async => [
                          item('casey'),
                          item('removed', removed: true),
                          item('Robin'),
                          item('Jamie'),
                          item('Lee'),
                          item('Sam')
                        ])))));
    await t.pumpAndSettle();
    expect(find.byType(HomeCommunityPreview), findsNWidgets(3));
    expect(find.textContaining('Secret spoiler'), findsNothing);
    expect(
        t
            .widget<ProfileAvatarView>(find.byType(ProfileAvatarView).first)
            .profileBadges,
        ['EARLY_ADOPTER']);
    expect(t.takeException(), isNull);
  });
  testWidgets(
      'account changes discard a previous viewer response; friendship changes reload',
      (t) async {
    final first = Completer<List<ActivityListItem>>(),
        second = Completer<List<ActivityListItem>>();
    final loads = <String>[];
    Future<List<ActivityListItem>> load(String owner) {
      loads.add(owner);
      return owner == 'first' ? first.future : second.future;
    }

    Widget app(String owner) => MaterialApp(
        home: Scaffold(body: HomeFriendsSection(userId: owner, load: load)));
    await t.pumpWidget(app('first'));
    await t.pumpWidget(app('second'));
    first.complete([item('Old friend')]);
    await t.pump();
    expect(find.byType(HomeCommunityPreview), findsNothing);
    second.complete([item('New friend')]);
    await t.pumpAndSettle();
    expect(find.byType(HomeCommunityPreview), findsOneWidget);
    EndorsementChanges.instance.friendshipChanged('second');
    await t.pump();
    expect(loads, ['first', 'second', 'second']);
    expect(t.takeException(), isNull);
  });
  testWidgets('opening a friend post is bounded and changing account clears it',
      (t) async {
    final auth = GuidanceAuth();
    final client = MockClient((_) async => http.Response('{}', 200));
    ApiClient.useClientForTesting(client);
    addTearDown(() {
      ApiClient.useClientForTesting(null);
      client.close();
      auth.dispose();
    });
    await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
            home: Scaffold(
                body: HomeFriendsSection(
                    userId: auth.dbUser!.id,
                    load: (_) async => [item('Robin')])))));
    await t.pumpAndSettle();
    await t.tap(find.byType(HomeCommunityPreview));
    await t.pumpAndSettle();
    expect(find.byType(ActivityTile), findsNWidgets(2));
    expect(find.byType(BottomSheet), findsOneWidget);
    auth.select(guideUser('different-viewer'));
    await t.pump();
    expect(find.byType(ActivityTile), findsNothing);
    expect(find.text('Return to Home'), findsOneWidget);
    await t.tap(find.text('Return to Home'));
    await t.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
      'failed preview offers retry and empty friend history invents no activity',
      (t) async {
    var attempts = 0;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: HomeFriendsSection(
                userId: 'casey',
                load: (_) async {
                  if (++attempts == 1) throw StateError('offline');
                  return [];
                }))));
    await t.pumpAndSettle();
    await t.tap(find.text('Try again'));
    await t.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('With your friends'), findsNothing);
    expect(t.takeException(), isNull);
  });
}
