import 'dart:math' as math;
import 'package:flutter/material.dart';

/// One quiet build, then a still pose. No perpetual ticker on a retained Home.
class PipPopcornBuilder extends StatefulWidget {
  const PipPopcornBuilder(
      {super.key, this.width = 82, this.pipAsset, this.imageKey});
  static const asset = 'assets/icon/pip_popcorn_builder.png';
  final double width;
  final String? pipAsset;
  final Key? imageKey;
  @override
  State<PipPopcornBuilder> createState() => _PipPopcornBuilderState();
}

class _PipPopcornBuilderState extends State<PipPopcornBuilder>
    with SingleTickerProviderStateMixin {
  late final _build = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 5200));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _build.stop();
      _build.value = 1;
    } else if (TickerMode.valuesOf(context).enabled) {
      if (!_build.isCompleted && !_build.isAnimating) _build.forward();
    } else {
      _build.stop();
    }
  }

  @override
  void dispose() {
    _build.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
          child: RepaintBoundary(
        child: SizedBox(
            width: widget.width,
            height: widget.width,
            child: AnimatedBuilder(
                animation: _build,
                builder: (context, _) {
                  final progress = _build.value;
                  final step = (progress * 6).clamp(0.0, 6.0);
                  final placing =
                      progress < 1 ? math.sin((step % 1) * math.pi) : 0.0;
                  return Stack(clipBehavior: Clip.none, children: [
                    Align(
                        alignment: Alignment.bottomLeft,
                        child: Transform.rotate(
                            angle: placing * .035,
                            alignment: Alignment.bottomCenter,
                            child: Image.asset(
                                widget.pipAsset ?? PipPopcornBuilder.asset,
                                key: widget.imageKey,
                                width: widget.width * .77,
                                height: widget.width,
                                cacheWidth: 256,
                                fit: BoxFit.contain,
                                excludeFromSemantics: true))),
                    Positioned.fill(
                        child: CustomPaint(painter: _StackPainter(step))),
                  ]);
                })),
      ));
}

class _StackPainter extends CustomPainter {
  const _StackPainter(this.step);
  final double step;
  // The same cream/gold popcorn geometry used by Popcorn Catch, at cue scale.
  static const _places = [
    Offset(.68, .86),
    Offset(.81, .86),
    Offset(.94, .86),
    Offset(.745, .73),
    Offset(.875, .73),
    Offset(.81, .60)
  ];
  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < _places.length; i++) {
      final target =
          Offset(_places[i].dx * size.width, _places[i].dy * size.height);
      if (step >= i + 1) {
        _kernel(canvas, target, size.width / 265);
      } else if (step >= i) {
        final t = Curves.easeInOutCubic.transform((step - i).clamp(0, 1));
        final hand = Offset(size.width * .59, size.height * .40);
        final point = Offset.lerp(hand, target, t)! -
            Offset(0, math.sin(t * math.pi) * size.height * .1);
        _kernel(canvas, point, size.width / 265);
      }
    }
  }

  void _kernel(Canvas canvas, Offset at, double scale) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(scale);
    final shape = Path()
      ..addOval(const Rect.fromLTWH(-12, -4, 14, 16))
      ..addOval(const Rect.fromLTWH(-4, -13, 16, 19))
      ..addOval(const Rect.fromLTWH(4, -4, 14, 17))
      ..addOval(const Rect.fromLTWH(-4, 3, 14, 14));
    canvas.drawPath(
        shape,
        Paint()
          ..color = const Color(0xff391347)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
    canvas.drawPath(shape, Paint()..color = const Color(0xfffff1cb));
    canvas.drawOval(const Rect.fromLTWH(0, 0, 7, 8),
        Paint()..color = const Color(0xffffc763));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StackPainter oldDelegate) => oldDelegate.step != step;
}
