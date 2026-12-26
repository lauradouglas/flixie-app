import 'dart:async';
import 'dart:convert';

import 'package:flixie_app/features/profile/presentation/widgets/activity_tile.dart';
import 'package:flixie_app/features/social/data/community_service.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../community_activity_feed_test.dart'
    show app, fixture, FixtureCommunity;
import '../../support/api_fixture.dart';

class _Feed extends FixtureCommunity {
  final heads = <Completer<CommunityHead?>>[];
  final savedReads = <String?>[];

  @override
  Future<CommunityHead?> feedHead({
    required bool following,
    required String filter,
    required String sort,
  }) {
    final request = Completer<CommunityHead?>();
    heads.add(request);
    return request.future;
  }

  @override
  Future<CommunityPage> load({
    String? cursor,
    String filter = 'all',
    String sort = 'latest',
    String? owner,
    bool saved = false,
    int? limit,
  }) async {
    if (!saved) return CommunityPage([fixture('first')], null);
    savedReads.add(cursor);
    if (cursor == null) return const CommunityPage([], 'after-hidden');
    if (savedReads.length == 2) throw StateError('Offline');
    return CommunityPage(List.generate(30, (i) => fixture('post-$i')), null);
  }
}

void main() {
  const service = CommunityService();
  const minute = Duration(minutes: 1);

  test(
      'Around Flixie excludes list posts and episode milestones even on an older server',
      () async {
    useApiFixture(MockClient((request) async => http.Response(
        jsonEncode({
          'items': [
            for (final type in [
              'movie-list-added',
              'show_progress',
              'show_rating',
              'movie-review'
            ])
              {
                'id': type,
                'type': type,
                'userId': 'friend',
                'username': 'Maya',
                'rating': 9
              }
          ],
        }),
        200)));
    final page = await service.load();
    expect(page.items.map((item) => item.type),
        [ActivityListType.showRating, ActivityListType.movieReview]);
    final saved = await service.load(saved: true);
    expect(saved.items.first.type, ActivityListType.movieListAdded);
  });

  test(
      'Discover and Following polls only read the top identity, including on previous servers',
      () async {
    final responses = [
      {
        'head': {'type': 'movie-review', 'id': 'a'}
      },
      {'head': null},
      {
        'items': [
          {'type': 'show-rating', 'id': 'b', 'avatar': 'unused'},
        ]
      },
      {'items': []},
      {
        'head': {'type': 'unknown', 'id': 'c'}
      },
    ];
    final queries = <Map<String, String>>[];
    useApiFixture(MockClient((request) async {
      expect(request.url.path, '/community/activity');
      queries.add(request.url.queryParameters);
      return http.Response(jsonEncode(responses.removeAt(0)), 200);
    }));
    Future<CommunityHead?> poll(bool following) => service.feedHead(
        following: following,
        filter: following ? 'shows' : 'films',
        sort: following ? 'latest' : 'for-you');
    expect(await poll(false), (type: ActivityListType.movieReview, id: 'a'));
    expect(await poll(false), isNull);
    expect(await poll(true), (type: ActivityListType.showRating, id: 'b'));
    expect(await poll(true), isNull);
    await expectLater(poll(false), throwsFormatException);
    expect(queries.first,
        {'view': 'head', 'limit': '1', 'filter': 'films', 'sort': 'for-you'});
    expect(queries[2], {
      'view': 'head',
      'limit': '1',
      'filter': 'shows',
      'sort': 'latest',
      'audience': 'following'
    });
    expect(queries.length, 5);
  });

  testWidgets(
      'the banner pauses polling until explicit refresh and keeps the displayed card',
      (tester) async {
    final feed = _Feed();
    await tester.pumpWidget(app(feed));
    await tester.pumpAndSettle();
    await tester.pump(minute);
    await tester.pump(minute);
    expect(feed.heads, hasLength(1));
    feed.heads.single
        .complete((type: ActivityListType.showReview, id: 'first'));
    await tester.pumpAndSettle();
    expect(find.text('New posts available'), findsOneWidget);
    expect(find.byKey(const ValueKey('community:movie-review:first')),
        findsOneWidget);
    await tester.pump(const Duration(minutes: 3));
    expect(feed.heads, hasLength(1));
    await tester.tap(find.text('New posts available'));
    await tester.pumpAndSettle();
    await tester.pump(minute);
    expect(feed.heads, hasLength(2));
    feed.heads.last.complete((type: ActivityListType.movieReview, id: 'first'));
    await tester.pumpAndSettle();
    expect(find.text('New posts available'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Saved keeps the cursor for an unavailable page, retries it and keeps the next card when unsaving',
      (tester) async {
    final feed = _Feed();
    await tester.pumpWidget(app(feed));
    await tester.pumpAndSettle();
    await tester.pump(minute);
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    feed.heads.single
        .complete((type: ActivityListType.movieReview, id: 'late'));
    await tester.pump(minute);
    await tester.pumpAndSettle();
    expect(feed.heads, hasLength(1));
    expect(find.text('New posts available'), findsNothing);
    expect(find.text('Your saved posts live here'), findsNothing);
    expect(feed.savedReads, [null]);
    await tester.tap(find.text('Show more'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(feed.savedReads, [null, 'after-hidden', 'after-hidden']);
    expect(find.byType(ActivityTile).evaluate().length, lessThan(30));
    final second = find.byKey(const ValueKey('community:movie-review:post-1'));
    final element = tester.element(second);
    await tester.tap(find.byTooltip('Unsave post').first);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('community:movie-review:post-0')),
        findsNothing);
    expect(tester.element(second), same(element));
    final last = find.byKey(const ValueKey('community:movie-review:post-29'));
    await tester.scrollUntilVisible(last, 500,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(last, findsOneWidget);
    expect(feed.savedReads, hasLength(3));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
