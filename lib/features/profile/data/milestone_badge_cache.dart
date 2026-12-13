import '../models/milestone_badge.dart';

/// Session-only own-profile badges. Other profiles always recheck permissions.
class MilestoneBadgeCache {
  static final instance = MilestoneBadgeCache();
  String? _owner;
  int _revision = 0;
  int get revision => _revision;
  List<MilestoneBadge>? _data;
  DateTime? _fetchedAt;
  Future<List<MilestoneBadge>>? _pending;

  void useOwner(String userId) {
    if (_owner == userId) return;
    clear();
    _owner = userId;
  }

  void clear() {
    invalidate();
    _owner = null;
  }

  void invalidate() {
    _revision++;
    _data = null;
    _fetchedAt = null;
    _pending = null;
  }

  void update(String userId, List<MilestoneBadge> badges, int revision) {
    if (_owner != userId || _revision != revision) return;
    invalidate();
    _data = List.unmodifiable(badges);
    _fetchedAt = DateTime.now();
  }

  Future<List<MilestoneBadge>> load(
      String userId, Future<List<MilestoneBadge>> Function() fetch) {
    if (_owner != userId) return fetch();
    if (_pending != null) return _pending!;
    if (_data != null &&
        _fetchedAt != null &&
        DateTime.now().difference(_fetchedAt!) < const Duration(minutes: 5)) {
      return Future.value(_data);
    }
    final revision = _revision;
    final request = fetch().then((badges) {
      if (_owner == userId && _revision == revision) {
        _data = List.unmodifiable(badges);
        _fetchedAt = DateTime.now();
      }
      return badges;
    }).whenComplete(() {
      if (_owner == userId && _revision == revision) _pending = null;
    });
    _pending = request;
    return request;
  }
}
