/// A small, insertion-ordered cache. Reads and replacements mark a key as used.
/// Peeking (e.g. to identify a failed request) leaves the eviction order alone.
class LruCache<K, V extends Object> {
  LruCache(this.capacity) : assert(capacity > 0);
  final int capacity;
  final _entries = <K, V>{};

  int get length => _entries.length;
  Map<K, V> get snapshot => Map.unmodifiable(_entries);
  V? peek(K key) => _entries[key];

  V? operator [](K key) {
    final value = _entries.remove(key);
    if (value != null) _entries[key] = value;
    return value;
  }

  void operator []=(K key, V value) {
    _entries.remove(key);
    _entries[key] = value;
    if (length > capacity) _entries.remove(_entries.keys.first);
  }

  void addAll(Map<K, V> entries) {
    entries.forEach((key, value) => this[key] = value);
  }

  void remove(K key) => _entries.remove(key);
  void removeWhere(bool Function(K, V) test) => _entries.removeWhere(test);
  void clear() => _entries.clear();
}

/// Remembers only the most recent distinct events in a long-running session.
class RecentIds {
  RecentIds(this.capacity) : assert(capacity > 0);
  final int capacity;
  final _ids = <String>{};

  bool add(String id) {
    final added = _ids.add(id);
    if (_ids.length > capacity) _ids.remove(_ids.first);
    return added;
  }

  bool contains(String? id) => _ids.contains(id);
  void clear() => _ids.clear();
}
