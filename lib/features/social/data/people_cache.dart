import 'package:flutter/foundation.dart';
import 'package:flixie_app/models/friendship.dart';
import 'starred_people.dart';

class FollowingPage {
  const FollowingPage(this.items, {this.nextCursor, this.legacy = false});
  final List<FriendshipUser> items;
  final String? nextCursor;
  final bool legacy;
}

typedef FollowingLoader = Future<FollowingPage> Function(
    String query, String? cursor);

/// One directory or search per account. A page is never treated as the entire
/// directory when searching beyond the people already loaded.
class PeopleCache extends ChangeNotifier {
  static final instance = PeopleCache();
  String? userId;
  List<FriendshipUser>? following;
  bool failed = false;
  bool retryMore = false;
  Future<void>? _pending;
  int _revision = 0;
  final _duringRead = <String, FriendshipUser?>{};
  String _query = '';
  String? _next;
  bool get hasMore => _next != null;
  bool get loading => _pending != null;
  bool covers(String query) =>
      _query == query || (_query.isEmpty && following != null && !hasMore);

  void selectAccount(String? id) {
    if (userId == id) return;
    userId = id;
    StarredPeople.instance.selectAccount(id);
    _reset('');
  }

  void _reset(String query) {
    invalidateRead();
    _query = query;
    _next = null;
    following = null;
    failed = false;
  }

  Future<void> load(FollowingLoader loader,
      {String query = '', bool refresh = false, bool more = false}) {
    if (more && (!hasMore || query != _query)) return Future.value();
    if (!covers(query) || (refresh && query != _query)) _reset(query);
    if (_pending != null) return _pending!;
    if (!refresh && !more && following != null) return Future.value();
    final revision = _revision;
    final cursor = more ? _next : null;
    failed = false;
    retryMore = more;
    return _pending = Future.sync(() => loader(query, cursor)).then((page) {
      if (revision != _revision) return;
      if (page.nextCursor != null && page.nextCursor == cursor) {
        throw const FormatException('Repeated Following cursor');
      }
      final rows = <String, FriendshipUser>{
        if (more)
          for (final person in following!) person.id: person,
        for (final person in page.items) person.id: person,
      };
      // A confirmed follow or unfollow wins over an older page response.
      for (final id in _duringRead.keys) {
        rows.remove(id);
      }
      following = List.unmodifiable([
        ...rows.values,
        ..._duringRead.values.whereType<FriendshipUser>(),
      ]);
      _next = page.nextCursor;
      if (page.legacy) _query = '';
    }).catchError((Object _) {
      if (revision == _revision) failed = true;
    }).whenComplete(() {
      if (revision != _revision) return;
      _duringRead.clear();
      _pending = null;
      notifyListeners();
    });
  }

  // Starring someone on Friends can move a previously unseen person ahead
  // of the current cursor. Re-read on the next open, never behind Friends.
  void starredOutsidePage(String id) {
    if ((hasMore || loading) &&
        !(following?.any((person) => person.id == id) ?? false)) {
      _reset('');
    }
  }

  void remove(String id) => _update(id, null);
  void add(FriendshipUser person) => _update(person.id, person);

  void _update(String id, FriendshipUser? person) {
    if (_pending != null) _duringRead[id] = person;
    if (following == null) return;
    following = List.unmodifiable([
      ...following!.where((u) => u.id != id),
      if (person != null) person,
    ]);
    notifyListeners();
  }

  void invalidateRead() {
    _revision++;
    _duringRead.clear();
    _pending = null;
  }
}
