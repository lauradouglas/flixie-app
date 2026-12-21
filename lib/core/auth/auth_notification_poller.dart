import 'dart:async';

/// Foreground fallback for missed push delivery. Wait for each read to finish
/// before scheduling the next, and never restart a stopped timer on completion.
class AuthNotificationPoller {
  Timer? _timer;
  int _generation = 0;

  void start({required Future<bool> Function() onTick}) {
    stop();
    final generation = _generation;
    var seconds = 30;
    void schedule() {
      _timer = Timer(Duration(seconds: seconds), () async {
        final success = await onTick();
        if (generation != _generation) return;
        seconds = success ? 30 : (seconds * 2).clamp(30, 120);
        schedule();
      });
    }

    schedule();
  }

  void stop() {
    _generation++;
    _timer?.cancel();
    _timer = null;
  }
}
