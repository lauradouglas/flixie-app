import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/continue_watching_show.dart';

/// Private presentation copies; restored progress never authorizes writes.
class ContinueWatchingStore {
  ContinueWatchingStore({this.scope = ApiClient.baseUrl});
  static final shared = ContinueWatchingStore();
  static const maxItems = 20, maxBytes = 96 * 1024;
  static const maxAge = Duration(days: 1);
  final String scope;
  String? _owner;
  int? _activity;
  Future<void> _queue = Future.value();

  void syncOwner(String? owner, {int? activity}) {
    final changed = _owner != owner;
    final progressChanged = !changed &&
        _activity != null &&
        activity != null &&
        _activity != activity;
    final previous = _owner;
    _owner = owner;
    _activity = activity;
    if (previous != null && (changed || progressChanged)) clear(previous);
  }

  String _key(String owner) =>
      'continue_watching_v1:${sha256.convert(utf8.encode('$scope\n$owner'))}';
  Future<T> _serial<T>(Future<T> Function() operation) {
    final result = _queue.then((_) => operation());
    _queue = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  Future<List<ContinueWatchingShow>?> read(String owner, {DateTime? now}) =>
      _serial(() async {
        try {
          final prefs = await SharedPreferences.getInstance();
          final raw = prefs.getString(_key(owner));
          if (raw == null || utf8.encode(raw).length > maxBytes) return null;
          final data = jsonDecode(raw) as Map<String, dynamic>;
          final age = (now ?? DateTime.now())
              .difference(DateTime.parse(data['savedAt'] as String));
          if (data['version'] != 1 ||
              data['owner'] != owner ||
              data['scope'] != scope ||
              age > maxAge ||
              age < const Duration(minutes: -5)) {
            return null;
          }
          final rows = data['items'] as List;
          if (rows.length > maxItems) return null;
          final items = rows
              .map((row) => ContinueWatchingShow.fromJson(
                      Map<String, dynamic>.from(row as Map))
                  .asCached())
              .toList();
          if (items.any((show) =>
                  show.showId <= 0 ||
                  show.name.trim().isEmpty ||
                  show.watchedEpisodes < 0 ||
                  show.totalEpisodes < 0) ||
              items.map((show) => show.showId).toSet().length != items.length) {
            return null;
          }
          return List.unmodifiable(items);
        } catch (_) {
          return null;
        }
      });

  Future<void> write(String owner, List<ContinueWatchingShow> items,
          {required bool Function() isCurrent, DateTime? now}) =>
      _serial(() async {
        try {
          if (!isCurrent()) return;
          final prefs = await SharedPreferences.getInstance();
          if (!isCurrent()) return;
          final raw = jsonEncode({
            'version': 1,
            'scope': scope,
            'owner': owner,
            'savedAt': (now ?? DateTime.now()).toUtc().toIso8601String(),
            'items': items.map((show) => show.toJson()).toList()
          });
          if (items.length > maxItems ||
              utf8.encode(raw).length > maxBytes ||
              items.any((show) => show.isCached)) {
            await prefs.remove(_key(owner));
          } else {
            await prefs.setString(_key(owner), raw);
          }
        } catch (_) {/* Presentation storage never fails a product action. */}
      });

  Future<void> clear(String owner) => _serial(() async {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove(_key(owner));
        } catch (_) {/* Memory and authentication clear independently. */}
      });
}
