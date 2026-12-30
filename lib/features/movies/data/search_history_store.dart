import 'dart:convert';
import '../models/search_history_entry.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The existing five-item, device-local search history (not account data).
class SearchHistoryStore {
  static const key = 'device_recent_searches_v1';
  static const limit = 5;
  static const detailsKey = 'device_recent_search_details_v1';
  Map<String, SearchHistoryEntry> details = {};
  Future<void> _writes = Future.value();

  Future<List<String>> read() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(key) ?? [];
    final recent = stored.take(limit).toList();
    details = {};
    try {
      final data = jsonDecode(prefs.getString(detailsKey) ?? '{}') as Map;
      for (final term in recent) {
        if (data[term] case final Map<String, dynamic> entry) {
          details[term] = SearchHistoryEntry.fromJson(entry);
        }
      }
    } catch (_) {
      // Plain queries remain usable if the optional presentation data is stale.
    }
    if (stored.length > limit) await write(recent);
    return recent;
  }

  Future<void> write(List<String> values) {
    final snapshot = List<String>.of(values);
    final extra = jsonEncode({
      for (final key in values)
        if (details[key] case final entry?) key: entry.toJson()
    });
    return _writes = _writes.catchError((Object _) {}).then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(key, snapshot);
      if (snapshot.isEmpty) {
        await prefs.remove(detailsKey);
      } else {
        await prefs.setString(detailsKey, extra);
      }
    });
  }
}
