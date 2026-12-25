import 'package:flixie_app/core/safety/safety_service.dart';
import 'dart:async';
import 'package:flixie_app/core/storage/lru_cache.dart';
import 'dart:convert';
import 'package:flixie_app/core/api/api_client.dart';

/// Coalesces visible cards and bookmark buttons into bounded, viewer-scoped reads.
class ActivityStateBatch {
  static final _cache = LruCache<
      String,
      ({
        DateTime time,
        Future<Map<String, dynamic>> value,
        String reaction
      })>(200);
  static final _pending = <String,
      ({
    Map<String, dynamic> target,
    Completer<Map<String, dynamic>> result
  })>{};
  static Timer? _timer;
  static String? _viewer;
  static bool _listening = false;
  static int _revision = -1, _generation = 0;

  static void clear() {
    _generation++;
    _timer?.cancel();
    _timer = null;
    _cache.clear();
    for (final entry in _pending.values) {
      entry.result.completeError(StateError('Activity viewer changed'));
    }
    _pending.clear();
  }

  /// Reactions can appear in both feeds. Leave queued reads alone: they have
  /// not gone to the server yet, so will already see the committed write.
  static void invalidate({
    required String viewer,
    required String owner,
    required String type,
    required String id,
  }) {
    if (viewer != _viewer) return;
    // Keep each audience's comments and bookmarks separate. Only the
    // reaction identity may be shared with an explicitly linked watch.
    final original = jsonEncode([owner, type, id]);
    final linked = _cache.peek(jsonEncode([false, owner, type, id]))?.reaction;
    _cache.removeWhere(
        (_, value) => value.reaction == original || value.reaction == linked);
  }

  static void _forgetFailed(String key, Future<Map<String, dynamic>> request) {
    if (identical(_cache.peek(key)?.value, request)) _cache.remove(key);
  }

  static Future<Map<String, dynamic>> load(
      {required String viewer,
      required String owner,
      required String type,
      required String id,
      required bool community,
      bool force = false}) {
    if (!_listening) {
      SafetyService.changes.addListener(clear);
      _listening = true;
    }
    if (_viewer != viewer || _revision != ApiClient.tokenRevision) {
      clear();
      _viewer = viewer;
      _revision = ApiClient.tokenRevision;
    }
    if (type.startsWith('watch-request') || type == 'unknown') {
      return Future.value({'reactions': <String, dynamic>{}});
    }
    final key = jsonEncode([community, owner, type, id]);
    final cached = _cache[key];
    if (!force &&
        cached != null &&
        DateTime.now().difference(cached.time).inSeconds < 20) {
      return cached.value;
    }
    final queued = _pending[key];
    if (queued != null) return queued.result.future;
    final completer = Completer<Map<String, dynamic>>();
    _pending[key] = (
      target: {
        'community': community,
        'ownerId': owner,
        'activityType': type,
        'activityId': id
      },
      result: completer
    );
    _cache[key] = (
      time: DateTime.now(),
      value: completer.future,
      reaction: jsonEncode([owner, type, id])
    );
    _timer ??= Timer(Duration.zero, _flush);
    return completer.future;
  }

  static Future<void> _flush() async {
    _timer = null;
    final generation = _generation;
    final entries = _pending.entries.toList();
    _pending.clear();
    for (var start = 0; start < entries.length; start += 50) {
      final batch = entries.skip(start).take(50).toList();
      try {
        if (generation != _generation) {
          throw StateError('Activity viewer changed');
        }
        Map data;
        try {
          data = await ApiClient.post('/community/activity-state', body: {
            'targets': batch.map((entry) => entry.value.target).toList(),
          }) as Map;
        } on ApiException catch (error) {
          // Deployment order is flexible: only an absent endpoint uses legacy reads.
          if (error.statusCode != 404 && error.statusCode != 405) rethrow;
          if (generation != _generation) {
            throw StateError('Activity viewer changed');
          }
          data = {
            'items': await Future.wait(
                batch.map((entry) => _legacy(entry.value.target)))
          };
        }
        if (generation != _generation) {
          throw StateError('Activity viewer changed');
        }
        final results = <String, Map<String, dynamic>>{};
        for (final row in data['items'] as List) {
          final value = Map<String, dynamic>.from(row as Map);
          results[jsonEncode([
            value['community'],
            value['ownerId'],
            value['activityType'],
            value['activityId']
          ])] = value;
        }
        for (final entry in batch) {
          final value = results[entry.key];
          if (value == null) {
            _forgetFailed(entry.key, entry.value.result.future);
            entry.value.result
                .completeError(StateError('Activity is unavailable'));
          } else {
            final cached = _cache.peek(entry.key);
            if (cached != null &&
                identical(cached.value, entry.value.result.future)) {
              if (value['reactionTarget']
                  case {
                    'ownerId': String owner,
                    'activityType': String type,
                    'activityId': String id
                  } when owner == value['ownerId']) {
                _cache[entry.key] = (
                  time: cached.time,
                  value: cached.value,
                  reaction: jsonEncode([owner, type, id])
                );
              }
            }
            entry.value.result.complete(value);
          }
        }
      } catch (error, stack) {
        for (final entry in batch) {
          _forgetFailed(entry.key, entry.value.result.future);
          if (!entry.value.result.isCompleted) {
            entry.value.result.completeError(error, stack);
          }
        }
      }
    }
  }

  static Future<Map<String, dynamic>> _legacy(
      Map<String, dynamic> target) async {
    final owner = Uri.encodeComponent(target['ownerId'] as String);
    final type = Uri.encodeComponent(target['activityType'] as String);
    final id = Uri.encodeComponent(target['activityId'] as String);
    if (target['community'] == true) {
      final values = await Future.wait([
        ApiClient.get('/community/reactions/$owner/$type/$id'),
        ApiClient.get('/community/posts/$owner/$type/$id/bookmark'),
      ]);
      return {
        ...target,
        'reactions': values[0],
        'saved': values[1]['saved'] == true
      };
    }
    final values =
        await ApiClient.get('/friends/activity-reactions/$owner') as Map;
    return {
      ...target,
      'reactions':
          values['${target['activityType']}:${target['activityId']}'] ??
              <String, dynamic>{}
    };
  }
}
