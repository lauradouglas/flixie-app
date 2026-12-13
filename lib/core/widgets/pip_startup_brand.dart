import 'dart:math';
import 'package:flutter/material.dart';
import 'pip_griddy.dart';

class PipStartupBrand extends StatelessWidget {
  const PipStartupBrand({super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final size = min(
            165.0, min(box.maxWidth, MediaQuery.sizeOf(context).height * .225));
        return Column(mainAxisSize: MainAxisSize.min, children: [
          PipGriddy(size: size),
          const SizedBox(height: 12),
          Image.asset(
            Theme.of(context).brightness == Brightness.light
                ? 'assets/icon/flixie_text_black.png'
                : 'assets/splash/pip/wordmark.png',
            height: 36,
            fit: BoxFit.contain,
            semanticLabel: 'Flixie',
          ),
        ]);
      });
}
