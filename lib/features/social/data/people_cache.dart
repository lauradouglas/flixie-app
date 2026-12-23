import 'starred_people.dart';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/models/friendship.dart';

/// Session-only directory cache, cleared when the authenticated account changes.
class PeopleCache extends ChangeNotifier {
  static final instance = PeopleCache();
  String? userId;
  List<FriendshipUser>? following;
  bool failed = false;
  Future<void>? _pending;
  int _revision = 0;
  // A follow can finish while the initial directory is still paging.
  final _duringRead = <String, FriendshipUser?>{};

  void selectAccount(String? id) {
    if (userId == id) return;
    userId = id;
    StarredPeople.instance.selectAccount(id);
    following = null;
    failed = false;
    invalidateRead();
  }

  Future<void> load(Future<List<FriendshipUser>> Function() loader,
      {bool refresh = false}) {
    if (!refresh && following != null) return Future.value();
    if (_pending != null) return _pending!;
    final revision = _revision;
    late final Future<void> work;
    work = () async {
      try {
        final result = await loader();
        if (revision != _revision) return;
        following = List.unmodifiable([
          ...result.where((person) => !_duringRead.containsKey(person.id)),
          ..._duringRead.values.whereType<FriendshipUser>(),
        ]);
        failed = false;
      } catch (_) {
        if (revision == _revision) failed = true;
      } finally {
        if (revision == _revision) {
          _duringRead.clear();
          _pending = null;
          notifyListeners();
        }
      }
    }();
    _pending = work;
    return work;
  }

  void remove(String id) => _update(id, null);
  void add(FriendshipUser person) => _update(person.id, person);

  void _update(String id, FriendshipUser? person) {
    if (_pending != null) _duringRead[id] = person;
    // A partial result must never be mistaken for a complete directory.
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
