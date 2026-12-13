import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:flixie_app/core/api/api_client.dart';

class ReminderDevice {
  const ReminderDevice(this.timezone, this.pushAllowed);
  final String timezone;
  final bool pushAllowed;
}

class ReturnReminderPreference {
  const ReturnReminderPreference(this.enabled);
  final bool enabled;
}

class ReturnReminderService {
  const ReturnReminderService({this.device = reminderDevice});
  final Future<ReminderDevice> Function() device;
  static Future<ReminderDevice> reminderDevice() async {
    final timezone = await FlutterTimezone.getLocalTimezone();
    final permission =
        await FirebaseMessaging.instance.getNotificationSettings();
    return ReminderDevice(
        timezone,
        permission.authorizationStatus == AuthorizationStatus.authorized ||
            permission.authorizationStatus == AuthorizationStatus.provisional);
  }

  String _path(String userId, [String suffix = '']) =>
      '/return-reminders$suffix?userId=${Uri.encodeComponent(userId)}';
  Future<ReturnReminderPreference> load(String userId) async {
    final data = await ApiClient.get(_path(userId)) as Map;
    if (data['enabled'] is! bool) {
      throw const FormatException('Invalid reminder preference');
    }
    return ReturnReminderPreference(data['enabled'] as bool);
  }

  Future<ReturnReminderPreference> save(String userId, bool enabled,
      {required bool Function() current}) async {
    // Opting out must always work, including when native permission/timezone lookup fails.
    final context =
        enabled ? await device() : const ReminderDevice('UTC', false);
    if (!current()) throw StateError('Account changed');
    final data = await ApiClient.post(_path(userId), body: {
      'enabled': enabled,
      'timezone': context.timezone,
      'pushAllowed': context.pushAllowed
    }) as Map;
    if (data['enabled'] is! bool) {
      throw const FormatException('Invalid reminder preference');
    }
    return ReturnReminderPreference(data['enabled'] as bool);
  }

  Future<void> foreground(String userId,
      {required bool Function() current}) async {
    final context = await device();
    if (!current()) return;
    await ApiClient.post(_path(userId, '/foreground'), body: {
      'timezone': context.timezone,
      'pushAllowed': context.pushAllowed
    });
  }
}

/// Foreground-only, per-session throttling. The server stores a timestamp only for opted-in accounts.
class ReturnReminderPresence {
  ReturnReminderPresence(
      {ReturnReminderService service = const ReturnReminderService(),
      DateTime Function()? now})
      : _service = service,
        _now = now ?? DateTime.now;
  final ReturnReminderService _service;
  final DateTime Function() _now;
  String? _owner;
  DateTime? _last;
  bool _disposed = false;
  int _generation = 0;
  void bind(String? userId) {
    if (_owner == userId || _disposed) return;
    _owner = userId;
    _last = null;
    _generation++;
    resumed();
  }

  Future<void> resumed() async {
    final owner = _owner, generation = _generation;
    if (_disposed ||
        owner == null ||
        (_last != null &&
            _now().difference(_last!) < const Duration(minutes: 5))) {
      return;
    }
    _last = _now();
    try {
      await _service.foreground(owner,
          current: () =>
              !_disposed && _owner == owner && _generation == generation);
    } catch (_) {/* Optional reminders must never interrupt opening the app. */}
  }

  void dispose() {
    _disposed = true;
    _owner = null;
    _generation++;
  }
}
