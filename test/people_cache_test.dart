import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/social/data/people_cache.dart';
import 'package:flixie_app/models/friendship.dart';

void main() {
  const person = FriendshipUser(id: 'a', username: 'Avery');
  test('preload is shared and repeated tab reads do not reload', () async {
    final cache = PeopleCache()..selectAccount('me');
    final response = Completer<List<FriendshipUser>>();
    var calls = 0;
    Future<FollowingPage> load(String query, String? cursor) {
      calls++;
      return response.future.then(FollowingPage.new);
    }

    final first = cache.load(load);
    final second = cache.load(load);
    response.complete([person]);
    await Future.wait([first, second]);
    await cache.load(load);
    expect(calls, 1);
    expect(cache.following!.single.id, 'a');
  });
  test(
      'unfollow cannot be undone by a stale read; account switch clears people',
      () async {
    final cache = PeopleCache()..selectAccount('me');
    await cache.load((_, __) async => const FollowingPage([person]));
    final response = Completer<List<FriendshipUser>>();
    final pending = cache.load(
        (_, __) => response.future.then(FollowingPage.new),
        refresh: true);
    cache.remove('a');
    response.complete([person]);
    await pending;
    expect(cache.following, isEmpty);
    final other = Completer<List<FriendshipUser>>();
    final old = cache.load((_, __) => other.future.then(FollowingPage.new),
        refresh: true);
    cache.selectAccount('other');
    other.complete([person]);
    await old;
    expect(cache.following, isNull);
  });
  test(
      'follow during preload keeps the rest of the list and replaces any stale duplicate',
      () async {
    final cache = PeopleCache()..selectAccount('me');
    final response = Completer<List<FriendshipUser>>();
    final pending =
        cache.load((_, __) => response.future.then(FollowingPage.new));
    const updated =
        FriendshipUser(id: 'a', username: 'Avery', profileBadges: ['FOUNDER']);
    cache.add(updated);
    expect(cache.following, isNull);
    const other = FriendshipUser(id: 'b', username: 'Blair');
    response.complete([other, person]);
    await pending;
    expect(cache.following, [other, updated]);
    cache.add(updated);
    expect(cache.following, [other, updated]);
  });
  test('failed refresh preserves visible people', () async {
    final cache = PeopleCache()..selectAccount('me');
    await cache.load((_, __) async => const FollowingPage([person]));
    await cache.load((_, __) async => throw StateError('offline'),
        refresh: true);
    expect(cache.following!.single.id, 'a');
  });
}
