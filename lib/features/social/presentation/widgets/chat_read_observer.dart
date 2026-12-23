import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/social/data/chat_service.dart';
import 'package:flixie_app/features/social/data/chat_unread_controller.dart';

/// Acknowledge messages only after their chat has rendered in the foreground.
class ChatReadObserver extends StatefulWidget {
  const ChatReadObserver(
      {super.key,
      required this.conversationId,
      required this.child,
      this.active = true,
      this.canMarkRead});
  final String conversationId;
  final Widget child;
  final bool active;
  final bool Function()? canMarkRead;
  @override
  State<ChatReadObserver> createState() => _ChatReadObserverState();
}

class _ChatReadObserverState extends State<ChatReadObserver>
    with WidgetsBindingObserver {
  Timer? _retry;
  int _delay = 1;
  (String, String, int)? _target;
  int _revision = 0;
  bool _saving = false;
  bool _acknowledged = false;
  bool _scheduled = false;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _visible = false;
      _cancelRetry();
    } else {
      setState(() {});
    }
  }

  void _cancelRetry() {
    _retry?.cancel();
    _retry = null;
    _delay = 1;
  }

  void _schedule() {
    if (!_visible ||
        _target == null ||
        _acknowledged ||
        _scheduled ||
        _saving ||
        _retry != null) {
      return;
    }
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) _read();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _read() async {
    final target = _target;
    if (!_visible ||
        target == null ||
        widget.canMarkRead?.call() == false ||
        ModalRoute.of(context)?.isCurrent != true ||
        context.read<AuthProvider>().dbUser?.id != target.$1 ||
        context.read<ChatUnreadController?>()?.countFor(target.$2) !=
            target.$3) {
      return;
    }
    final revision = _revision;
    _saving = true;
    try {
      await ChatService.markRead(target.$2, target.$1);
      // Firestore can lag behind a successful PATCH.
      if (mounted && revision == _revision) _acknowledged = true;
    } catch (_) {
      if (mounted && _visible && revision == _revision) {
        _retry = Timer(Duration(seconds: _delay), () {
          _retry = null;
          _schedule();
        });
        if (_delay < 32) _delay *= 2;
      }
    } finally {
      _saving = false;
      if (mounted) _schedule();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelRetry();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final conversationId = widget.conversationId;
    final count = context.select<ChatUnreadController?, int>(
        (unread) => unread?.countFor(conversationId) ?? 0);
    final user = context.select<AuthProvider?, String?>((a) => a?.dbUser?.id);
    final target =
        user == null || count == 0 ? null : (user, conversationId, count);
    if (_target != target) {
      _revision++;
      _target = target;
      _acknowledged = false;
      _cancelRetry();
    }
    _visible = widget.active &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
        ModalRoute.isCurrentOf(context) == true &&
        TickerMode.valuesOf(context).enabled &&
        widget.canMarkRead?.call() != false;
    if (!_visible) _cancelRetry();
    _schedule();
    return widget.child;
  }
}
