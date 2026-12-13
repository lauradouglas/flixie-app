import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/home/presentation/home_startup_preparation.dart';

class ObservedValue<T> extends ValueNotifier<T> {
  ObservedValue(super.value);
  bool get observed => hasListeners;
}

void main() {
  testWidgets('prepares artwork after data and releases only after artwork',
      (t) async {
    final ready = ObservedValue(false);
    final artwork = Completer<void>();
    final cancelled = Completer<void>();
    var warms = 0;
    bool? result;
    final preparation = prepareHomeStartup(
        signals: [ready],
        isCurrent: () => true,
        dataReady: () => ready.value,
        warmArtwork: () {
          warms++;
          return artwork.future;
        },
        cancelled: cancelled.future)
      ..then((value) => result = value);
    await t.pump();
    expect(warms, 0);
    expect(result, isNull);
    ready.value = true;
    await t.pump();
    expect(warms, 1);
    expect(result, isNull);
    artwork.complete();
    await t.pump();
    expect(await preparation, isTrue);
    expect(ready.observed, isFalse);
    ready.dispose();
  });

  testWidgets('a slow source times out and removes its listener', (t) async {
    final ready = ObservedValue(false);
    bool? result;
    prepareHomeStartup(
            signals: [ready],
            isCurrent: () => true,
            dataReady: () => ready.value,
            warmArtwork: () async => fail('Unready data must not warm artwork'),
            cancelled: Completer<void>().future)
        .then((value) => result = value);
    await t.pump(const Duration(seconds: 4));
    expect(result, isFalse);
    expect(ready.observed, isFalse);
    ready.dispose();
  });

  testWidgets('account change or route disposal cannot publish ready artwork',
      (t) async {
    final signal = ObservedValue(0);
    final cancelled = Completer<void>();
    final artwork = Completer<void>();
    var current = true;
    bool? result;
    prepareHomeStartup(
            signals: [signal],
            isCurrent: () => current,
            dataReady: () => true,
            warmArtwork: () => artwork.future,
            cancelled: cancelled.future)
        .then((value) => result = value);
    current = false;
    cancelled.complete();
    await t.pump();
    expect(result, isFalse);
    artwork.complete();
    await t.pump();
    expect(result, isFalse);
    expect(signal.observed, isFalse);
    signal.dispose();
  });

  testWidgets('failed artwork uses ready data without an endless splash',
      (t) async {
    final result = prepareHomeStartup(
        signals: const [],
        isCurrent: () => true,
        dataReady: () => true,
        warmArtwork: () => Future.error(StateError('Image unavailable')),
        cancelled: Completer<void>().future);
    await t.pump();
    expect(await result, isTrue);
  });
}
