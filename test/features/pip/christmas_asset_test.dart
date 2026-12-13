import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/pip/models/pip_collection.dart';
import 'package:flixie_app/features/curated_lists/models/curated_list.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Christmas reward and collection artwork is bundled and decodable',
      () async {
    const reward = CuratedReward(
        type: 'PIP', key: 'christmasLights', name: 'Christmas Pip');
    expect(reward.asset, PipCollection.asset('christmasLights'));
    final data = await rootBundle.load(reward.asset!);
    final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    final frame = await codec.getNextFrame();
    expect(frame.image.width, greaterThan(0));
    expect(frame.image.height, greaterThan(0));
    frame.image.dispose();
    codec.dispose();
  });
}
