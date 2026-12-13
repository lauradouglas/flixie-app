import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/offline_library_journey.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(834, 1194)
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'offline restart browse and account clearing at $size / $scale',
          (t) => runOfflineLibraryJourney(t, size: size, scale: scale));
    }
  }
}
