import 'package:flutter/material.dart';
import 'package:flixie_app/core/widgets/preference_switch.dart';
import 'package:flixie_app/core/widgets/notification_opt_in.dart';
import 'package:flixie_app/core/auth/push_notification_service.dart';
import '../../data/return_reminder_service.dart';

class ReturnReminderSetting extends StatefulWidget {
  const ReturnReminderSetting(
      {super.key,
      required this.userId,
      required this.isCurrentUser,
      this.service = const ReturnReminderService(),
      this.showPermissionChoice = true});
  final String userId;
  final bool Function() isCurrentUser;
  final ReturnReminderService service;
  final bool showPermissionChoice;
  @override
  State<ReturnReminderSetting> createState() => _ReturnReminderSettingState();
}

class _ReturnReminderSettingState extends State<ReturnReminderSetting> {
  ReturnReminderPreference? _value;
  bool _busy = false;
  String? _error;
  int _generation = 0;
  bool _current(int generation) =>
      mounted && generation == _generation && widget.isCurrentUser();
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ReturnReminderSetting oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      _generation++;
      _value = null;
      _error = null;
      _load();
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final value = await widget.service.load(widget.userId);
      if (_current(generation)) setState(() => _value = value);
    } catch (_) {
      if (_current(generation)) {
        setState(
            () => _error = 'Couldn’t load occasional check-ins. Please retry.');
      }
    } finally {
      if (_current(generation)) setState(() => _busy = false);
    }
  }

  Future<void> _save(bool enabled) async {
    final generation = _generation;
    if (_busy || !_current(generation)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final value = await widget.service
          .save(widget.userId, enabled, current: () => _current(generation));
      if (_current(generation)) setState(() => _value = value);
    } catch (_) {
      if (_current(generation)) {
        setState(() => _error = 'Check-ins weren’t changed. Please retry.');
      }
    } finally {
      if (_current(generation)) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('Occasional check-ins')),
          PreferenceSwitch(
              value: _value?.enabled,
              loading: _busy,
              onChanged: _busy || _value == null ? null : _save),
        ]),
        const SizedBox(height: 8),
        const Text(
            'A gentle diary, TV or watchlist reminder after time away. At most one every two weeks, during your local daytime. Other updates take priority.'),
        const SizedBox(height: 8),
        const Text(
            'When enabled, Flixie keeps your latest app-open time and timezone for these reminders. Switch off whenever you like.'),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!),
          TextButton(
              onPressed: _busy ? null : _load,
              child: const Text('Retry check-ins'))
        ],
        if (_value?.enabled == true && widget.showPermissionChoice)
          NotificationOptIn(
              message:
                  'Phone notification permission also applies to check-ins.',
              enable: () async {
                final generation = _generation;
                final owner = widget.userId;
                final allowed =
                    await PushNotificationService.enableNotifications();
                if (_current(generation)) {
                  await widget.service
                      .foreground(owner, current: () => _current(generation));
                }
                return allowed;
              }),
      ]));
}
