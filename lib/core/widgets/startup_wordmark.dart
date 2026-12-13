import 'dart:async';

import 'package:flutter/material.dart';

/// Approved wordmark artwork shared by the projection intro and Home header.
class StartupWordmark extends StatelessWidget {
  const StartupWordmark({
    super.key,
    this.width = launchWidth,
    this.brightness,
  });

  static const launchWidth = 162.0;
  static const launchHeight = 66.0;
  static const aspectRatio = launchWidth / launchHeight;
  static const darkAsset = 'assets/splash/pip/wordmark.png';
  static const lightAsset = 'assets/icon/flixie_text_black.png';

  final double width;
  final Brightness? brightness;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: width / aspectRatio,
        child: Image.asset(
          (brightness ?? Theme.of(context).brightness) == Brightness.dark
              ? darkAsset
              : lightAsset,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          semanticLabel: 'Flixie',
        ),
      );
}

/// Decode branding while native launch is still visible, before Flutter paints.
Future<void> warmStartupWordmarks() async {
  await Future.wait([
    for (final asset in [
      StartupWordmark.darkAsset,
      StartupWordmark.lightAsset,
      'assets/icon/flixie_f_transparent.png'
    ])
      _warm(asset),
  ]);
}

Future<void> _warm(String asset) async {
  final ready = Completer<void>();
  final stream = AssetImage(asset).resolve(ImageConfiguration.empty);
  final listener = ImageStreamListener(
    (_, __) {
      if (!ready.isCompleted) ready.complete();
    },
    onError: (Object error, StackTrace? stack) {
      if (!ready.isCompleted) ready.completeError(error, stack);
    },
  );
  stream.addListener(listener);
  try {
    await ready.future;
  } finally {
    stream.removeListener(listener);
  }
}
