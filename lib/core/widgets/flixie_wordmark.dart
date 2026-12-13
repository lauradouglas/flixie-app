import 'package:flutter/material.dart';

import 'package:flixie_app/core/widgets/startup_wordmark.dart';

class FlixieWordmark extends StatelessWidget {
  const FlixieWordmark({
    super.key,
    this.fontSize = 24,
    this.fontWeight = FontWeight.w800,
    this.letterSpacing = -0.5,
    this.textAlign,
    this.foregroundColor,
  });

  final double fontSize;
  final FontWeight fontWeight;
  final double letterSpacing;
  final TextAlign? textAlign;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    // All colour variants use the approved lettering and optical ie position.
    // A foreground override selects the artwork for its surrounding surface.
    final foreground = foregroundColor;
    return StartupWordmark(
      width: fontSize * 2.8,
      brightness: foreground == null
          ? null
          : foreground.computeLuminance() > .5
              ? Brightness.dark
              : Brightness.light,
    );
  }
}

/// Keeps inline branding together with the same lettering as standalone logos.
TextSpan flixieWordmarkSpan({
  double fontSize = 24,
  FontWeight fontWeight = FontWeight.w800,
  double letterSpacing = -0.5,
  String? fontFamily,
  Color foregroundColor = Colors.white,
}) {
  return TextSpan(
    children: [
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: FlixieWordmark(
          fontSize: fontSize,
          fontWeight: fontWeight,
          letterSpacing: letterSpacing,
          foregroundColor: foregroundColor,
        ),
      ),
    ],
  );
}
