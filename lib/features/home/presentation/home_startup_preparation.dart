import 'dart:async';
import 'package:flutter/foundation.dart';

/// Waits for usable first-viewport data and artwork, never the full library.
/// The route/account owner can cancel; a failed image still allows usable data.
Future<bool> prepareHomeStartup({
  required List<Listenable> signals,
  required bool Function() isCurrent,
  required bool Function() dataReady,
  required Future<void> Function() warmArtwork,
  required Future<void> cancelled,
  Duration budget = const Duration(seconds: 4),
}) {
  final completion = Completer<bool>();
  var warming = false;
  void finish(bool ready) {
    if (!completion.isCompleted) completion.complete(ready);
  }

  void changed() {
    if (completion.isCompleted) return;
    if (!isCurrent()) return finish(false);
    if (!dataReady() || warming) return;
    warming = true;
    Future<void>.sync(warmArtwork).then((_) {
      finish(isCurrent() && dataReady());
    }, onError: (Object _, StackTrace __) {
      finish(isCurrent() && dataReady());
    });
  }

  final deadline = Timer(budget, () => finish(false));
  for (final signal in signals) {
    signal.addListener(changed);
  }
  cancelled.then((_) => finish(false));
  changed();
  return completion.future.whenComplete(() {
    deadline.cancel();
    for (final signal in signals) {
      signal.removeListener(changed);
    }
  });
}
