import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/models/conversation.dart';
import 'package:flixie_app/models/group_watch_request.dart';
import '../../data/group_service.dart';
import '../../data/request_service.dart';

/// A chat owns its plan state for as long as this viewer is on the screen.
/// A null queue key represents the legacy conversation-wide lookup.
class DirectChatPlans extends ChangeNotifier {
  DirectChatPlans(this.conversationId, this.userId);

  final String conversationId, userId;
  final _plans = <String, GroupWatchRequest>{};
  final _linked = <String, String>{};
  final _direct = <String>{};
  final _requested = <String>{};
  final _pending = <String?>{};
  bool _legacyLoaded = false;
  bool _disposed = false;
  Future<void>? _draining;

  String? idFor(ChatMessage message) =>
      message.watchRequestId ?? _linked[message.id];
  GroupWatchRequest? planFor(ChatMessage message) =>
      _plans[idFor(message)] ?? _plans[_linked[message.id]];
  bool isDirect(String id) => _direct.contains(id);

  /// Runs on incoming windows and history pages, independent of row builds.
  Future<void> observe(Iterable<ChatMessage> messages) {
    if (_disposed) return Future.value();
    for (final message in messages) {
      if (message.type != 'watch_request') continue;
      final id = message.watchRequestId;
      final metadata = message.watchRequestPayload?['metadata'];
      if (id != null && metadata is Map && metadata['requestType'] != null) {
        _direct.add(id);
        if (_requested.add(id)) _pending.add(id);
      } else if (!_legacyLoaded && planFor(message) == null) {
        _legacyLoaded = true;
        _pending.add(null);
      }
    }
    return _start();
  }

  /// Responding or returning from details can change just this card.
  Future<void> refresh(String? id) {
    if (_disposed) return Future.value();
    if (id != null && isDirect(id)) {
      _requested.add(id);
      _pending.add(id);
    } else {
      _legacyLoaded = true;
      _pending.add(null);
    }
    return _start();
  }

  Future<void> _start() {
    if (_pending.isEmpty) return _draining ?? Future.value();
    return _draining ??= _drain();
  }

  Future<void> _drain() async {
    try {
      while (!_disposed && _pending.isNotEmpty) {
        final batch = _pending.take(4).toList();
        _pending.removeAll(batch);
        await Future.wait(batch.map(_load));
        if (!_disposed) notifyListeners();
      }
    } finally {
      _draining = null;
    }
  }

  Future<void> _load(String? id) async {
    try {
      final plans = id == null
          ? await GroupService.getConversationWatchRequests(conversationId,
              filter: WatchRequestFilter.all, userId: userId)
          : [await RequestService.getChatWatchPlan(id, userId)];
      if (_disposed) return;
      for (final plan in plans) {
        if (id == null && _direct.contains(plan.id)) continue;
        _plans[plan.id] = plan;
        if (plan.databaseRequestId case final alias?) _plans[alias] = plan;
        if (plan.linkedMessageId case final message?) {
          _linked[message] = plan.id;
        }
      }
    } catch (error) {
      // Retain the embedded card. A subsequent page or detail visit can retry.
      if (id == null) {
        _legacyLoaded = false;
      } else {
        _requested.remove(id);
      }
      logger.w('Could not load chat plan: $error');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _pending.clear();
    super.dispose();
  }
}
