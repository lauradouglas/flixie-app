import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Bounded, device-local matching. IDs in this store never enter event payloads.
class AvailabilityAlertAttribution {
  AvailabilityAlertAttribution({DateTime Function()? now})
      : _now = now ?? DateTime.now;
  static const storageKey = 'analytics_availability_alerts_v1';
  static const window = Duration(days: 7);
  final DateTime Function() _now;
  String? _account;
  bool _enabled = false;
  bool _configured = false;
  int _generation = 0;
  Future<void> _queue = Future.value();

  void configure(String? account, bool enabled) {
    if (_configured && _account == account && _enabled == enabled) return;
    _configured = true;
    _account = account;
    _enabled = enabled;
    _generation++;
    // Clear on sign-out, account switch or consent withdrawal. On first binding
    // after process launch, a matching persisted owner may resume attribution.
    final owner = account;
    _queue = _queue.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      final data = _decode(prefs.getString(storageKey));
      if (!enabled || owner == null || data['owner'] != owner) {
        await prefs.remove(storageKey);
      }
    }).catchError((Object _) {});
  }

  Map<String, dynamic> _decode(String? raw) {
    try {
      return raw == null
          ? {}
          : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  Future<Map<String, Object>?> _run(
      Map<String, Object>? Function(List<Map<String, dynamic>>)
          operation) async {
    final generation = _generation;
    final account = _account;
    Map<String, Object>? result;
    _queue = _queue.then((_) async {
      if (!_enabled || account == null || generation != _generation) return;
      final prefs = await SharedPreferences.getInstance();
      if (generation != _generation || !_enabled) return;
      final data = _decode(prefs.getString(storageKey));
      final entries = <Map<String, dynamic>>[];
      if (data['owner'] == account && data['entries'] is List) {
        for (final value in data['entries'] as List) {
          if (value is! Map) continue;
          final entry = Map<String, dynamic>.from(value);
          final time = DateTime.tryParse('${entry['at']}');
          if (time == null) continue;
          final age = _now().difference(time);
          if (!age.isNegative && age <= window) entries.add(entry);
        }
      }
      result = operation(entries);
      if (generation != _generation || !_enabled) {
        result = null;
        return;
      }
      await prefs.setString(
          storageKey,
          jsonEncode({
            'owner': account,
            'entries': entries.reversed.take(100).toList().reversed.toList()
          }));
    }).catchError((Object _) {
      result = null;
    });
    await _queue;
    return generation == _generation && _enabled ? result : null;
  }

  static const events = {
    'SUBSCRIPTION_AVAILABLE',
    'NEW_EPISODE_RELEASE',
    'NEW_SEASON_RELEASE',
    'WATCHLIST_DIGEST',
    'WATCHLIST_MOVIE_DIGEST'
  };

  Future<Map<String, Object>?> opened(Map<String, dynamic> payload,
      {required String surface, String? notificationId}) async {
    if (!const {'push', 'inbox'}.contains(surface) ||
        payload['type'] != 'AVAILABILITY_ALERT' ||
        !events.contains(payload['event']) ||
        payload['recipientId'] != _account) {
      return null;
    }
    final event = payload['event'] as String;
    final id = payload['attributionToken']?.toString() ??
        notificationId ??
        payload['notificationId']?.toString();
    final route = Uri.tryParse('${payload['route'] ?? ''}');
    final grouped =
        event == 'WATCHLIST_DIGEST' || event == 'WATCHLIST_MOVIE_DIGEST';
    final mediaType = payload['mediaType'] == 'movie' ? 'movie' : 'show';
    final mediaId = int.tryParse('${payload['mediaId']}');
    final sources = <String>[];
    try {
      final decoded = jsonDecode(
          '${payload['attributionTokens'] ?? payload['sourceNotificationIds']}');
      if (decoded is List) {
        sources.addAll(decoded.whereType<String>().take(32));
      }
    } catch (_) {}
    final movieTokens = <String, String>{};
    try {
      final decoded = jsonDecode('${payload['attributionMovieTokens']}');
      if (decoded is Map) {
        for (final entry in decoded.entries.take(32)) {
          if (int.tryParse('${entry.key}') != null && entry.value is String) {
            movieTokens['${entry.key}'] = entry.value as String;
          }
        }
      }
    } catch (_) {}
    // A batch has no notificationId; its source IDs provide a stable local key.
    final key = id ??
        (sources.isNotEmpty
            ? sources.join('|')
            : payload['_transportMessageId']?.toString() ??
                payload['gcm.message_id']?.toString());
    if (key == null || key.isEmpty || key.length > 20000) return null;
    return _run((entries) {
      final existing = entries.where((e) => e['key'] == key).firstOrNull;
      final parameters = <String, Object>{
        'alert_kind': event.toLowerCase(),
        'alert_scope': grouped ? 'grouped' : 'single',
        'open_surface': surface
      };
      if (existing != null) {
        // Inbox selection of a member inherits its actual grouped push origin.
        if (surface == 'inbox' && !grouped && existing['selected'] != true) {
          existing['selected'] = true;
          return {..._parameters(existing), 'open_surface': surface};
        }
        return null;
      }
      final parent = entries
          .where((e) =>
              e['sources'] is List &&
              ((e['sources'] as List).contains(id) ||
                  sources
                      .any((token) => (e['sources'] as List).contains(token))))
          .lastOrNull;
      final entry = <String, dynamic>{
        'key': key,
        'at': _now().toUtc().toIso8601String(),
        ...parameters,
        'sources': sources,
        'movieTokens': movieTokens,
        'inboxAt': _now().toUtc().toIso8601String(),
        if (mediaId != null && mediaId > 0) 'target': '$mediaType:$mediaId',
        if (payload['episodeId'] != null) 'episode': '${payload['episodeId']}',
        if (payload['seasonNumber'] != null)
          'season': '${payload['seasonNumber']}',
        if (event == 'WATCHLIST_MOVIE_DIGEST')
          'date': route?.queryParameters['availableOn'],
        'selected': surface == 'inbox'
      };
      if (parent != null) {
        entry['alert_scope'] = 'grouped';
        entry['alert_kind'] = parent['alert_kind'];
        entry['open_surface'] = 'push';
        entry['at'] = parent['at'];
        entry['pushSources'] = parent['sources'];
      }
      entries.add(entry);
      return {..._parameters(entry), 'open_surface': surface};
    });
  }

  Map<String, Object> _parameters(Map<String, dynamic> entry) => {
        'alert_kind': '${entry['alert_kind']}',
        'alert_scope': '${entry['alert_scope']}',
        'open_surface': '${entry['open_surface']}',
      };

  /// A daily film digest opens a date-filtered Watchlist. Only selections from
  /// that exact filtered list become targets; unrelated watchlist visits don't.
  Future<Map<String, Object>?> selectMovie(int id, String date) =>
      _run((entries) {
        final parent = entries
            .where((e) => e['date'] == date && e['target'] == null)
            .lastOrNull;
        if (parent == null || id <= 0) return null;
        final key = '${parent['key']}:movie:$id';
        if (entries.any((e) => e['key'] == key)) return null;
        final selected = {
          ...parent,
          'key': key,
          'target': 'movie:$id',
          'selected': true
        };
        // The day's inbox digest may have grown since the push was opened.
        // Attribute to that push only if this exact film belonged to its batch.
        final movieToken = parent['movieTokens'] is Map
            ? (parent['movieTokens'] as Map)['$id']
            : null;
        if (parent['open_surface'] == 'push' &&
            (parent['pushSources'] is! List ||
                !(parent['pushSources'] as List).contains(movieToken))) {
          selected['open_surface'] = 'inbox';
          selected['alert_kind'] = 'watchlist_movie_digest';
          selected['at'] = parent['inboxAt'];
        }
        entries.add(selected);
        return _parameters(selected);
      });

  Future<Map<String, Object>?> watched(String type, int id,
          {int? episodeId, int? seasonNumber}) =>
      _run((entries) {
        final matches = entries
            .where((e) =>
                e['target'] == '$type:$id' &&
                e['converted'] != true &&
                (e['episode'] == null || e['episode'] == '$episodeId') &&
                (e['season'] == null || e['season'] == '$seasonNumber'))
            .toList();
        if (matches.isEmpty) return null;
        final match = matches.last;
        // One successful outcome per alert/title, including repeat logs/bulk actions.
        for (final entry in matches) {
          entry['converted'] = true;
        }
        final age = _now().difference(DateTime.parse(match['at'] as String));
        return {
          ..._parameters(match),
          'content_type': type,
          'watch_kind': type == 'movie' ? 'film_log' : 'episode_progress',
          'time_to_watch':
              age < const Duration(hours: 24) ? 'within_24h' : 'days_1_to_7'
        };
      });
}
