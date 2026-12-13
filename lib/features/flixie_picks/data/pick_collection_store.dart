import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// A two-hour, device-only article selection. No account writes happen here.
class PickCollectionStore {
  const PickCollectionStore();
  static const instance = PickCollectionStore();
  static const key = 'pick_collection_v1';
  Future<Map<String, dynamic>?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return null;
    try {
      if (raw.length > 65536) throw const FormatException();
      final data = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final slug = data['slug'];
      if (slug is! String ||
          !RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(slug) ||
          data['expires'] is! int ||
          data['expires'] <= DateTime.now().millisecondsSinceEpoch ||
          data['rows'] is! Map ||
          (data['owner'] != null && data['owner'] is! String)) {
        throw const FormatException();
      }
      return data;
    } catch (_) {
      await clear();
      return null;
    }
  }

  Future<void> write(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(key, jsonEncode(data))) {
      await prefs.reload();
      throw StateError('Could not keep these choices on this device');
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.remove(key)) {
      await prefs.reload();
      throw StateError('Could not clear the selection');
    }
  }

  Future<void> clearAccount() async {
    if ((await read())?['owner'] != null) await clear();
  }

  /// The router returns only to this explicitly chosen post, before optional
  /// setup. Binding is local; signup never logs a watch or completes setup.
  Future<String?> claimPending(String owner) async {
    final data = await read();
    if (data == null || data['pending'] != true) return null;
    if (data['owner'] != null && data['owner'] != owner) {
      await clear();
      return null;
    }
    if (data['owner'] == null) {
      data['owner'] = owner;
      await write(data);
    }
    return '/picks/${data['slug']}/choose';
  }
}
