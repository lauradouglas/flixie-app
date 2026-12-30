import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flixie_app/core/storage/library_image_warmup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Exercise the real poster layout with local artwork and no CDN traffic.
Future<void> primeLibraryPosters(
    WidgetTester t, Map<String, String> posters) async {
  await t.runAsync(() async {
    for (final MapEntry(key: key, value: asset) in posters.entries) {
      final provider = CachedNetworkImageProvider(
          'https://image.tmdb.org/t/p/w342/fixture-$key.jpg');
      final bytes = await rootBundle
          .load(asset.startsWith('assets/') ? asset : 'assets/images/$asset');
      final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      codec.dispose();
      final row =
          libraryPosterWarmupProvider(provider.url, t.view.devicePixelRatio);
      for (final cacheKey in [
        provider,
        CachedNetworkImageProvider(
            provider.url.replaceFirst('/w342/', '/w154/')),
        await row.obtainKey(ImageConfiguration.empty)
      ]) {
        PaintingBinding.instance.imageCache.putIfAbsent(
            cacheKey,
            () => OneFrameImageStreamCompleter(
                Future.value(ImageInfo(image: frame.image.clone()))));
      }
      frame.image.dispose();
    }
  });
}
