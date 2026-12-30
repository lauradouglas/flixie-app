import 'package:flixie_app/features/home/presentation/widgets/home_friends_section.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_activity_story.dart';
import 'package:flixie_app/features/profile/presentation/widgets/activity_reaction_controls.dart';
import 'package:flixie_app/features/profile/presentation/widgets/activity_feed_card.dart';
import 'package:flixie_app/features/profile/presentation/widgets/activity_tile.dart';
import 'package:flixie_app/features/social/data/activity_state_batch.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import '../../support/film_guidance_fixture.dart';
import 'support/home_activity_fixture.dart';

http.Response _json(Object value, [int status = 200]) =>
    http.Response(jsonEncode(value), status,
        headers: {'content-type': 'application/json; charset=utf-8'});
void main() {
  setUp(ActivityStateBatch.clear);
  tearDown(() {
    ActivityStateBatch.clear();
    ApiClient.useClientForTesting(null);
  });
  for (final community in [false, true]) {
    testWidgets(
        'Home ${community ? 'public' : 'friend'} stories add, change and remove reactions and sync full posts',
        (t) async {
      final auth = GuidanceAuth();
      addTearDown(auth.dispose);
      final item = activityFixture(ActivityListType.movieReview);
      String? mine;
      final writes = <http.Request>[];
      Map<String, Object?> summary() => {
            'counts': {
              '❤️': mine == '❤️' ? 3 : 2,
              if (mine != null && mine != '❤️') mine!: 1
            },
            'mine': mine
          };
      ApiClient.useClientForTesting(MockClient((request) async {
        if (request.method == 'PUT') {
          writes.add(request);
          mine = jsonDecode(request.body)['reaction'] as String?;
          return _json(summary());
        }
        return _json({
          'items': [
            for (final target in jsonDecode(request.body)['targets'] as List)
              {...target, 'reactions': summary(), 'commentCount': 0}
          ]
        });
      }));
      await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: MaterialApp(
              home: Scaffold(
                  body: SingleChildScrollView(
                      child: Column(children: [
            if (community)
              HomeActivityStory(
                  item: item, community: true, onOpen: () {}, onProfile: () {})
            else
              HomeFriendsSection(
                  userId: auth.dbUser!.id, load: (_) async => [item]),
            ActivityTile(item: item, community: community),
          ]))))));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byTooltip('React'));
      await t.tap(find.byTooltip('React'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Thumbs up'));
      await t.pumpAndSettle();
      expect(
          t
              .widget<ActivityReactionControls>(
                  find.byType(ActivityReactionControls))
              .reactions
              .mine,
          '👍');
      expect(
          t
              .widget<ActivityFeedCard>(find.byType(ActivityFeedCard))
              .reactions
              .mine,
          '👍');
      expect(
          writes.single.url.path,
          community
              ? '/community/reactions/${item.userId}/${item.type.value}/${item.id}'
              : '/friends/activity-reactions/${item.userId}');
      expect(jsonDecode(writes.single.body)['activityId'], item.id);
      await t.tap(find.byTooltip('React'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Love').last);
      await t.pumpAndSettle();
      expect(jsonDecode(writes.last.body)['reaction'], '❤️');
      expect(
          t
              .widget<ActivityReactionControls>(
                  find.byType(ActivityReactionControls))
              .reactions
              .mine,
          '❤️');
      expect(
          t
              .widget<ActivityFeedCard>(find.byType(ActivityFeedCard))
              .reactions
              .mine,
          '❤️');
      final count = find.descendant(
          of: find.byType(ActivityReactionControls), matching: find.text('3'));
      await t.ensureVisible(count);
      await t.tap(count);
      await t.pumpAndSettle();
      expect(jsonDecode(writes.last.body)['reaction'], isNull);
      expect(
          find.descendant(
              of: find.byType(ActivityReactionControls),
              matching: find.text('2')),
          findsOneWidget);
      expect(
          t
              .widget<ActivityFeedCard>(find.byType(ActivityFeedCard))
              .reactions
              .mine,
          isNull);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
  testWidgets('failed Home reaction rolls back and offers Retry', (t) async {
    final auth = GuidanceAuth();
    addTearDown(auth.dispose);
    var fail = true;
    String? mine;
    ApiClient.useClientForTesting(MockClient((request) async {
      if (request.method == 'PUT') {
        if (fail) return _json({'error': 'Fictional failure'}, 400);
        mine = jsonDecode(request.body)['reaction'] as String?;
        return _json({
          'counts': {'👍': 1},
          'mine': mine
        });
      }
      return _json({
        'items': [
          for (final target in jsonDecode(request.body)['targets'] as List)
            {
              ...target,
              'reactions': {'counts': {}, 'mine': null}
            }
        ]
      });
    }));
    await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
                    child: HomeActivityStory(
                        item: activityFixture(ActivityListType.movieRating),
                        onOpen: () {},
                        onProfile: () {}))))));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('React'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Thumbs up'));
    await t.pumpAndSettle();
    expect(
        t
            .widget<ActivityReactionControls>(
                find.byType(ActivityReactionControls))
            .reactions
            .mine,
        isNull);
    expect(find.text('Couldn’t save your reaction'), findsOneWidget);
    fail = false;
    await t.tap(find.text('Retry'));
    await t.pumpAndSettle();
    expect(mine, '👍');
    expect(
        t
            .widget<ActivityReactionControls>(
                find.byType(ActivityReactionControls))
            .reactions
            .mine,
        '👍');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('a late reaction response cannot populate another account',
      (t) async {
    final auth = GuidanceAuth();
    addTearDown(auth.dispose);
    final pending = Completer<http.Response>();
    ApiClient.useClientForTesting(MockClient((request) async {
      if (request.method == 'PUT') return pending.future;
      return _json({
        'items': [
          for (final target in jsonDecode(request.body)['targets'] as List)
            {
              ...target,
              'reactions': {'counts': {}, 'mine': null}
            }
        ]
      });
    }));
    await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
                    child: HomeActivityStory(
                        item: activityFixture(ActivityListType.movieRating),
                        onOpen: () {},
                        onProfile: () {}))))));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('React'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Love').last);
    await t.pumpAndSettle();
    auth.select(guideUser('another-fictional-viewer'));
    await t.pumpAndSettle();
    pending.complete(_json({
      'counts': {'❤️': 1},
      'mine': '❤️'
    }));
    await t.pumpAndSettle();
    expect(
        t
            .widget<ActivityReactionControls>(
                find.byType(ActivityReactionControls))
            .reactions
            .mine,
        isNull);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
