import 'package:flutter/material.dart';
import 'flixie_wordmark.dart';

class CinemaWordmark extends StatelessWidget {
  const CinemaWordmark({super.key, required this.fontSize});
  final double fontSize;

  @override
  Widget build(BuildContext context) => HeroMode(
        // Retained navigation branches stay mounted while offstage. Their
        // logos must not become flight destinations for the visible branch.
        enabled: TickerMode.valuesOf(context).enabled &&
            !MediaQuery.disableAnimationsOf(context),
        child: Hero(
          tag: 'cinema-auth-wordmark',
          createRectTween: (begin, end) => RectTween(begin: begin, end: end),
          flightShuttleBuilder: _wordmarkFlight,
          child: Material(
            color: Colors.transparent,
            child: FlixieWordmark(fontSize: fontSize),
          ),
        ),
      );
}

Widget _wordmarkFlight(
    BuildContext context,
    Animation<double> animation,
    HeroFlightDirection direction,
    BuildContext fromContext,
    BuildContext toContext) {
  final from = fromContext.findAncestorWidgetOfExactType<CinemaWordmark>()!;
  final to = toContext.findAncestorWidgetOfExactType<CinemaWordmark>()!;
  return AnimatedBuilder(
    animation: animation,
    builder: (context, _) {
      final progress = direction == HeroFlightDirection.pop
          ? 1 - animation.value
          : animation.value;
      // Text must fit the flying bounds throughout the size change; otherwise
      // the destination's full-size glyphs wrap or clip inside the smaller logo.
      return FittedBox(
        key: const ValueKey('cinema-wordmark-flight'),
        fit: BoxFit.contain,
        alignment: Alignment.centerLeft,
        child: Material(
          color: Colors.transparent,
          child: FlixieWordmark(
              fontSize:
                  from.fontSize + (to.fontSize - from.fontSize) * progress),
        ),
      );
    },
  );
}
