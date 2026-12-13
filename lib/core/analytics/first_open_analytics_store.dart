import 'package:shared_preferences/shared_preferences.dart';

/// Remembers a new installation without reporting existing installs on upgrade.
class FirstOpenAnalyticsStore {
  FirstOpenAnalyticsStore({required this.enabled});

  static const key = 'analytics_first_open_v1';
  final bool enabled;
  Future<void>? _preparation;
  bool _pending = false;

  /// Run before other bootstrap code writes preferences on a fresh install.
  Future<void> prepareLaunch() => _preparation ??= _prepare();

  Future<void> _prepare() async {
    if (!enabled) return;
    try {
      final preferences = await SharedPreferences.getInstance();
      final state = preferences.getString(key);
      if (state == 'pending') {
        _pending = true;
      } else if (state == null) {
        // Any pre-existing app preference is evidence of an older installation.
        final fresh = preferences.getKeys().isEmpty;
        if (await preferences.setString(key, fresh ? 'pending' : 'ignored')) {
          _pending = fresh;
        }
      }
    } catch (_) {
      // Missing storage must never interrupt startup or invent a new install.
      _pending = false;
    }
  }

  /// Claims before dispatch, favouring at-most-once alerts over retry duplicates.
  Future<bool> claim() async {
    await prepareLaunch();
    if (!_pending) return false;
    _pending = false;
    try {
      final preferences = await SharedPreferences.getInstance();
      return await preferences.setString(key, 'reported');
    } catch (_) {
      return false;
    }
  }

  /// A later settings opt-in must not replay a previously declined first open.
  Future<void> decline() async {
    await prepareLaunch();
    if (!_pending) return;
    _pending = false;
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(key, 'ignored');
    } catch (_) {
      // Consent still takes effect if local persistence is unavailable.
    }
  }
}
