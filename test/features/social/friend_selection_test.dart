import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/features/social/presentation/utils/friend_selection.dart';

void main() {
  const people = [
    FriendshipUser(id: 'one', username: 'AlienFan', firstName: 'Casey'),
    FriendshipUser(id: 'two', username: 'OdysseyFan', firstName: 'Robin'),
    FriendshipUser(id: 'three', username: 'SpiderFan', firstName: 'Casey'),
    FriendshipUser(id: 'four', username: 'ObsessionFan'),
  ];
  test('the source order is preserved and the original list stays unchanged',
      () {
    final visible = selectFriends(people, userOf: (p) => p);
    expect(visible.map((p) => p.id), ['one', 'two', 'three', 'four']);
    expect(people.first.id, 'one');
  });
  test('search uses the complete display name and ignores a legacy surname',
      () {
    final friend = FriendshipUser.fromJson({
      'id': 'fixture',
      'username': 'filmfan',
      'firstName': 'Cinema Cat',
      'lastName': 'Legacy',
    });
    List<FriendshipUser> search(String query) =>
        selectFriends([friend], userOf: (p) => p, query: query);
    expect(search('cinema cat'), [friend]);
    expect(search('legacy'), isEmpty);
  });

  test('name and username matching preserves source order', () {
    expect(
        selectFriends(people, userOf: (p) => p, query: ' CASEY ')
            .map((p) => p.id),
        ['one', 'three']);
    expect(selectFriends(people, userOf: (p) => p, query: 'Odyssey').single.id,
        'two');
    expect(selectFriends(people, userOf: (p) => p, query: 'missing'), isEmpty);
  });
}
