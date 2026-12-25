import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_update.dart';

/// A device-local high-water mark. The older welcome receipt is sampled
/// before routing so the first walkthrough can reach existing installations.
class WhatsNewStore {
  WhatsNewStore(this._prefs,
      {required bool existingInstall, List<AppUpdate> updates = appUpdates}) {
    if (updates.isEmpty) return;
    final current = updates.first;
    final saved = _prefs.get(_key);
    if (saved is int && saved >= current.revision) return;
    if (current.walkthrough != null &&
        (saved is int || (saved == null && existingInstall))) {
      _pending = current;
    } else {
      // Fresh installs and list-only changes are available in Settings.
      unawaited(_remember(current));
    }
  }

  static const _key = 'whats_new.revision.v1';
  final SharedPreferences _prefs;
  AppUpdate? _pending;
  AppUpdate? get pending => _pending;

  void shown(AppUpdate update) {
    if (_pending?.revision != update.revision) return;
    _pending = null;
    unawaited(_remember(update));
  }

  Future<void> _remember(AppUpdate update) async {
    try {
      await _prefs.setInt(_key, update.revision);
    } catch (_) {
      // An unavailable preference store must not block startup or replay.
    }
  }
}
