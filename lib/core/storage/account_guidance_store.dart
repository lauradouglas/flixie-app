import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Claims one contextual introduction per account on this installation.
/// Storage problems fall back to quiet feedback, never a failed product action.
class AccountGuidanceStore {
  const AccountGuidanceStore();
  static final _claimed = <String>{};

  Future<bool> claim(String owner, String topic,
      {required bool Function() isCurrent}) async {
    if (owner.isEmpty || !isCurrent()) return false;
    final key = 'account_guidance_v1:$owner:$topic';
    if (!_claimed.add(key)) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!isCurrent()) {
        _claimed.remove(key);
        return false;
      }
      if (prefs.getBool(key) == true) return false;
      if (!await prefs.setBool(key, true)) return false;
      return isCurrent();
    } catch (_) {
      return false;
    }
  }

  @visibleForTesting
  static void resetSession() => _claimed.clear();
}
