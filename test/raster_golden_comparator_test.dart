import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'support/raster_golden_comparator.dart';

void main() {
  test('rounding comparator remains installed when registered tests execute',
      () {
    expect(goldenFileComparator, isA<RasterGoldenComparator>());
  });
  test('only the reviewed macOS minor version selects its own references', () {
    expect(RasterGoldenComparator.isMacOS272('Version 27.2.1 (Build 26B131)'),
        isTrue);
    expect(
        RasterGoldenComparator.isMacOS272('Version 27.2 (Build 26B1)'), isTrue);
    for (final os in [
      'Version 15.6.1',
      'Version 27.1',
      'Version 27.20',
      'Version 27.3',
      'unknown'
    ]) {
      expect(RasterGoldenComparator.isMacOS272(os), isFalse);
    }
  });

  test('both renderers have independent references for exactly seven images',
      () {
    final file = File('test/raster_golden_comparator_test.dart').absolute.uri;
    final original = RasterGoldenComparator(file, useMacOS272: false);
    final local = RasterGoldenComparator(file, useMacOS272: true);
    final images = Directory('test/goldens/macos-27.2')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.png'));
    expect(images, hasLength(7));
    for (final image in images) {
      final key = Uri.parse('goldens/${image.uri.pathSegments.last}');
      expect(original.getTestUri(key, null), key);
      expect(File.fromUri(file.resolveUri(key)).existsSync(), isTrue);
      expect(file.resolveUri(local.getTestUri(key, null)), image.absolute.uri);
      expect(local.getTestUri(key, 2), original.getTestUri(key, 2));
    }
    final other = Uri.parse('goldens/direct_movie_agreement.png');
    expect(local.getTestUri(other, null), other);
  });

  final baseline = Uint8List.fromList(List.filled(40000, 128));
  test('allows at most five sparse two-level RGB changes in 10000 pixels', () {
    final actual = Uint8List.fromList(baseline);
    expect(isRasterRounding(actual, baseline), isTrue);
    for (var i = 0; i < 5; i++) {
      actual[i * 4] += 2;
    }
    expect(isRasterRounding(actual, baseline), isTrue);
    actual[20]++;
    expect(isRasterRounding(actual, baseline), isFalse);
  });
  test('rejects even one meaningful colour change or alpha change', () {
    final actual = Uint8List.fromList(baseline)..[0] = 131;
    expect(isRasterRounding(actual, baseline), isFalse);
    actual[0] = 128;
    actual[3]++;
    expect(isRasterRounding(actual, baseline), isFalse);
  });
  test('rejects changed buffer dimensions and widespread rounding', () {
    expect(isRasterRounding(Uint8List(4), baseline), isFalse);
    final actual = Uint8List.fromList(baseline);
    for (var i = 0; i < actual.length; i += 4) {
      actual[i]++;
    }
    expect(isRasterRounding(actual, baseline), isFalse);
  });
}
