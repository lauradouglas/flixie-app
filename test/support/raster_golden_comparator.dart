import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Allows only sparse, near-identical RGB rounding across macOS renderers.
/// Alpha, dimensions, and meaningful pixel changes remain exact failures.
bool isRasterRounding(Uint8List actual, Uint8List expected) {
  if (actual.length != expected.length ||
      actual.length % 4 != 0 ||
      actual.isEmpty) {
    return false;
  }
  var changed = 0;
  final maxChanged = (actual.length ~/ 4 * .0005).floor(); // 0.05% of pixels
  for (var i = 0; i < actual.length; i += 4) {
    if (actual[i + 3] != expected[i + 3]) return false;
    var differs = false;
    for (var channel = 0; channel < 3; channel++) {
      final delta = (actual[i + channel] - expected[i + channel]).abs();
      if (delta > 2) return false;
      differs |= delta != 0;
    }
    if (differs && ++changed > maxChanged) return false;
  }
  return true;
}

class RasterGoldenComparator extends LocalFileComparator {
  RasterGoldenComparator(super.testFile, {bool? useMacOS272})
      : _useMacOS272 = useMacOS272 ??
            (Platform.isMacOS && isMacOS272(Platform.operatingSystemVersion));

  final bool _useMacOS272;

  @visibleForTesting
  static bool isMacOS272(String version) =>
      RegExp(r'^Version 27\.2(?:\.|\s|$)').hasMatch(version);

  // Reviewed from clean main on macOS 27.2. Select one reference before
  // comparison. A missing or mismatched reference must fail on either host.
  static const _macOS272Goldens = {
    'goldens/chat_activity_reply_option_b.png',
    'goldens/group_recap.png',
    'goldens/group_recap_large_text.png',
    'goldens/library_import_entry_390.png',
    'goldens/library_import_entry_1024.png',
    'goldens/watch_request_chat_cards.png',
    'goldens/watch_request_movie_options.png',
  };

  @override
  Uri getTestUri(Uri key, int? version) {
    final golden = super.getTestUri(key, version);
    if (_useMacOS272 && _macOS272Goldens.contains(golden.toString())) {
      return golden.resolve('macos-27.2/${golden.pathSegments.last}');
    }
    return golden;
  }

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final expected = Uint8List.fromList(await getGoldenBytes(golden));
    if (listEquals(imageBytes, expected)) return true;
    final actualCodec = await ui.instantiateImageCodec(imageBytes);
    final expectedCodec = await ui.instantiateImageCodec(expected);
    final actualImage = (await actualCodec.getNextFrame()).image;
    final expectedImage = (await expectedCodec.getNextFrame()).image;
    try {
      if (actualImage.width == expectedImage.width &&
          actualImage.height == expectedImage.height) {
        final actualPixels =
            (await actualImage.toByteData())!.buffer.asUint8List();
        final expectedPixels =
            (await expectedImage.toByteData())!.buffer.asUint8List();
        if (isRasterRounding(actualPixels, expectedPixels)) return true;
      }
    } finally {
      actualImage.dispose();
      expectedImage.dispose();
      actualCodec.dispose();
      expectedCodec.dispose();
    }
    // Preserve Flutter's normal failure images and diagnostic output.
    return super.compare(imageBytes, golden);
  }
}
