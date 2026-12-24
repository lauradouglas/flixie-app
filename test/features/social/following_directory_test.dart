import 'dart:async';
import 'dart:convert';

import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/social/data/community_service.dart';
import 'package:flixie_app/features/social/data/people_cache.dart';
import 'package:flixie_app/features/social/presentation/widgets/people_directory.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/api_fixture.dart';

http.Response _page(List<String> names, {String? next, bool legacy = false}) =>
    http.Response(
        jsonEncode({
          if (!legacy) 'view': 'directory',
          'items': [
            for (final name in names)
              {
                'id': name,
                'username': name,
                'profileBadges': ['EARLY_ADOPTER'],
              }
          ],
          'nextCursor': next
        }),
        200);

void main() {
  final cache = PeopleCache.instance;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    cache.selectAccount('viewer');
  });
  tearDown(() => cache.selectAccount(null));

  Future<void> show(
      WidgetTester tester, Future<http.Response> Function(Uri) read) async {
    useApiFixture(MockClient((request) async {
      if (request.url.path == '/community/stars') {
        return http.Response('{"ids":["Ripley"]}', 200);
      }
      expect(request.url.path, '/community/following/people');
      return read(request.url);
    }));
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: PeopleDirectory(
                    userId: 'viewer',
                    friends: [FriendshipUser(id: 'Ash', username: 'Ash')])))));
    await tester.pumpAndSettle();
  }

  testWidgets(
      'Friends skips Following, which keeps stars and badges and retries only the requested page',
      (tester) async {
    final reads = <Uri>[];
    await show(tester, (uri) async {
      reads.add(uri);
      if (reads.length == 1) return _page(['Ripley', 'Ash'], next: 'older');
      if (reads.length == 2) return http.Response('{}', 403);
      return _page(['Ash', 'Dallas']);
    });
    expect(reads, isEmpty);
    await tester.tap(find.text('Following'));
    await tester.pumpAndSettle();
    expect(reads.single.queryParameters, {'view': 'directory'});
    expect(tester.getTopLeft(find.text('Ripley')).dy,
        lessThan(tester.getTopLeft(find.text('Ash')).dy));
    expect(find.text('@Ash · Friends'), findsOneWidget);
    expect(
        tester
            .widgetList<ProfileAvatarView>(find.byType(ProfileAvatarView))
            .map((v) => v.profileBadges),
        everyElement(['EARLY_ADOPTER']));
    await tester.ensureVisible(find.text('Load more people'));
    await tester.tap(find.text('Load more people'));
    await tester.pumpAndSettle();
    expect(find.text('Ripley'), findsOneWidget);
    final retry = find.text('Couldn’t load following. Retry');
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(reads.map((u) => u.queryParameters['cursor']),
        [null, 'older', 'older']);
    expect(find.text('Dallas'), findsOneWidget);
    expect(find.text('Ash'), findsOneWidget);
    expect(find.text('Load more people'), findsNothing);
    await tester.ensureVisible(find.text('Friends 1'));
    await tester.tap(find.text('Friends 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Following'));
    await tester.pumpAndSettle();
    expect(reads, hasLength(3));
  });

  testWidgets('search reaches beyond the first page and discards late results',
      (tester) async {
    final reads = <Uri>[];
    final lateResult = Completer<http.Response>();
    await show(tester, (uri) async {
      reads.add(uri);
      return switch (uri.queryParameters['q']) {
        'dal' => await lateResult.future,
        'lambert' => _page(['Lambert']),
        _ => _page(['Ash'], next: 'more')
      };
    });
    await tester.tap(find.text('Following'));
    await tester.pumpAndSettle();
    for (final text in ['d', 'da', 'dal']) {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 260));
    await tester.enterText(find.byType(TextField), 'Lambert');
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pumpAndSettle();
    lateResult.complete(_page(['Dallas']));
    await tester.pumpAndSettle();
    expect(reads.map((u) => u.queryParameters['q']), [null, 'dal', 'lambert']);
    expect(reads.last.queryParameters.containsKey('cursor'), isFalse);
    expect(find.text('@Lambert'), findsOneWidget);
    expect(cache.following!.single.username, 'Lambert');
    await tester.enterText(find.byType(TextField), '');
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pumpAndSettle();
    expect(reads.last.queryParameters, {'view': 'directory'});
    expect(find.text('Ash'), findsOneWidget);
  });

  test(
      'starring an unseen friend resets a partial directory before it can skip that person',
      () async {
    const ash = FriendshipUser(id: 'ash', username: 'Ash');
    await cache
        .load((_, __) async => const FollowingPage([ash], nextCursor: 'next'));
    cache.starredOutsidePage('ash');
    expect(cache.following, [ash]);
    cache.starredOutsidePage('ripley');
    expect(cache.following, isNull);
    expect(cache.hasMore, isFalse);
  });

  test('legacy ID pages still supply a complete searchable directory on demand',
      () async {
    final reads = <Uri>[];
    useApiFixture(MockClient((req) async {
      reads.add(req.url);
      return reads.length == 1
          ? _page(['Ash'], legacy: true, next: 'ash')
          : _page(['Ripley'], legacy: true);
    }));
    const service = CommunityService();
    await cache.load(service.followedPeople, query: 'ripley');
    expect(reads.last.queryParameters, {'cursor': 'ash'});
    expect(cache.following!.map((u) => u.username), ['Ash', 'Ripley']);
    await cache.load(service.followedPeople, query: 'ash');
    expect(reads, hasLength(2));
    expect(cache.hasMore, isFalse);
  });

  test('pending page is shared, respects unfollows and cannot cross accounts',
      () async {
    const ash = FriendshipUser(id: 'ash', username: 'Ash');
    const ripley = FriendshipUser(id: 'ripley', username: 'Ripley');
    final pending = Completer<FollowingPage>();
    var reads = 0;
    Future<FollowingPage> read(String query, String? cursor) async {
      reads++;
      if (cursor == null) return const FollowingPage([ash], nextCursor: 'next');
      return pending.future;
    }

    await cache.load(read);
    final more = cache.load(read, more: true);
    final repeat = cache.load(read, more: true);
    cache.remove('ash');
    pending.complete(const FollowingPage([ash, ripley], nextCursor: 'later'));
    await Future.wait([more, repeat]);
    expect(cache.following, [ripley]);
    expect(reads, 2);
    final last = Completer<FollowingPage>();
    final old = cache.load((_, __) => last.future, more: true);
    cache.selectAccount('other');
    last.complete(const FollowingPage([ash]));
    await old;
    expect(cache.following, isNull);
    expect(cache.hasMore, isFalse);
  });
}
