import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/show.dart';
import '../models/season_rating_reminder.dart';

/// One recent invitation per account/environment; dismissals survive rewatches.
/// Serialized optional storage never changes the outcome of an episode save.
class SeasonRatingReminderStore extends ChangeNotifier {
  SeasonRatingReminderStore({String? scope})
      : scope = scope ?? ApiClient.baseUrl;
  static final shared = SeasonRatingReminderStore();
  final String scope;
  Future<void>? _queue;
  static const maxBytes = 24 * 1024, maxDismissals = 128;
  static const maxAge = Duration(days: 14);
  String _key(String owner) =>
      'season_reminder_v1:${sha256.convert(utf8.encode('$scope\n$owner'))}';
  Future<T> _serial<T>(Future<T> Function() task) async {
    final previous = _queue;
    final done = Completer<void>();
    _queue = done.future;
    if (previous != null) await previous;
    try {
      return await task();
    } finally {
      if (identical(_queue, done.future)) _queue = null;
      done.complete();
    }
  }

  Map<String, dynamic> _read(SharedPreferences prefs, String owner) {
    final raw = prefs.getString(_key(owner));
    if (raw == null || utf8.encode(raw).length > maxBytes) return {};
    try {
      final value = jsonDecode(raw) as Map<String, dynamic>;
      if (value['owner'] != owner || value['scope'] != scope) return {};
      final dismissed = value['dismissed'];
      if (dismissed is! List ||
          dismissed.length > maxDismissals ||
          dismissed
              .any((e) => e is! String || !RegExp(r'^\d+:\d+$').hasMatch(e))) {
        return {};
      }
      if (value['pending'] != null) {
        try {
          SeasonRatingReminder.fromJson(
              value['pending'] as Map<String, dynamic>);
        } catch (_) {
          value.remove('pending');
        }
      }
      return value;
    } catch (_) {
      return {};
    }
  }

  Future<void> _write(
      SharedPreferences prefs, String owner, Map<String, dynamic> value) async {
    final raw = jsonEncode({'owner': owner, 'scope': scope, ...value});
    if (utf8.encode(raw).length <= maxBytes) {
      await prefs.setString(_key(owner), raw);
    }
  }

  Future<SeasonRatingReminder?> pending(String owner, {DateTime? now}) =>
      _serial(() async {
        try {
          final prefs = await SharedPreferences.getInstance();
          final data = _read(prefs, owner), raw = data['pending'];
          if (raw is! Map<String, dynamic>) return null;
          final value = SeasonRatingReminder.fromJson(raw);
          final age = (now ?? DateTime.now()).difference(value.completedAt);
          if (value.showId <= 0 ||
              value.seasonNumber <= 0 ||
              value.showTitle.trim().isEmpty ||
              value.episodeIds.isEmpty ||
              value.episodeIds.length > 500 ||
              value.episodeIds.any((id) => id <= 0) ||
              age.isNegative ||
              age > maxAge ||
              (data['dismissed'] as List? ?? []).contains(value.key)) {
            return null;
          }
          return value;
        } catch (_) {
          return null;
        }
      });

  Future<void> observe(String owner, TvShow before, TvShow after,
          {bool allowNew = true,
          required bool Function() isCurrent,
          DateTime? now}) =>
      _update(owner, after.id,
          completed: () =>
              allowNew ? newlyCompletedSeason(before, after, now: now) : null,
          incomplete: (number) => !isSeasonComplete(after, number, now: now),
          isCurrent: isCurrent);

  /// A single-episode receipt says nothing about other seasons.
  Future<void> observeNext(String owner, int showId, int seasonNumber,
          SeasonRatingReminder? completion,
          {required bool Function() isCurrent}) =>
      _update(owner, showId,
          completed: () => completion,
          incomplete: (number) => number == seasonNumber && completion == null,
          isCurrent: isCurrent);

  Future<void> _update(String owner, int showId,
          {required SeasonRatingReminder? Function() completed,
          required bool Function(int) incomplete,
          required bool Function() isCurrent}) =>
      _serial(() async {
        try {
          if (!isCurrent()) return;
          final prefs = await SharedPreferences.getInstance();
          if (!isCurrent()) return;
          final data = _read(prefs, owner);
          final raw = data['pending'];
          var changed = false;
          if (raw is Map<String, dynamic> &&
              raw['showId'] == showId &&
              incomplete(raw['seasonNumber'] as int)) {
            data.remove('pending');
            changed = true;
          }
          final next = completed();
          final dismissed = data['dismissed'] as List? ?? [];
          if (next != null && !dismissed.contains(next.key)) {
            data['pending'] = next.toJson();
            changed = true;
          }
          if (!changed || !isCurrent()) return;
          data['dismissed'] = dismissed;
          await _write(prefs, owner, data);
          if (isCurrent()) notifyListeners();
        } catch (_) {
          /* Optional feedback cannot fail confirmed viewing progress. */
        }
      });

  Future<void> retire(String owner, SeasonRatingReminder reminder) =>
      _serial(() async {
        try {
          final prefs = await SharedPreferences.getInstance();
          final data = _read(prefs, owner);
          final dismissed = List<String>.from(data['dismissed'] as List? ?? [])
            ..remove(reminder.key)
            ..add(reminder.key);
          data['dismissed'] = dismissed
              .skip((dismissed.length - maxDismissals).clamp(0, maxDismissals))
              .toList();
          final raw = data['pending'];
          if (raw is Map &&
              raw['showId'] == reminder.showId &&
              raw['seasonNumber'] == reminder.seasonNumber) {
            data.remove('pending');
          }
          await _write(prefs, owner, data);
          notifyListeners();
        } catch (_) {
          /* The mounted controller still hides a declined reminder. */
        }
      });

  Future<void> invalidateEpisodes(String owner, int showId, Iterable<int> ids,
          {required bool Function() isCurrent}) =>
      _serial(() async {
        try {
          if (!isCurrent()) return;
          final prefs = await SharedPreferences.getInstance();
          if (!isCurrent()) return;
          final data = _read(prefs, owner), raw = data['pending'];
          if (raw is! Map ||
              raw['showId'] != showId ||
              !(raw['episodeIds'] as List).any(ids.contains)) {
            return;
          }
          data.remove('pending');
          await _write(prefs, owner, data);
          if (isCurrent()) notifyListeners();
        } catch (_) {
          /* Current server progress is also checked before presentation. */
        }
      });
}
