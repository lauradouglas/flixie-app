import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

/// Quiet activity feedback; reduced motion keeps all three dots still.
class StartupLoadingDots extends StatefulWidget {
  const StartupLoadingDots({super.key});

  @override
  State<StartupLoadingDots> createState() => _StartupLoadingDotsState();
}

class _StartupLoadingDotsState extends State<StartupLoadingDots>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200));
  bool _reduced = false, _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground = WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  }

  void _sync() {
    if (_reduced || !_foreground || !TickerMode.valuesOf(context).enabled) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
      child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (index) {
                final wave = _reduced
                    ? .65
                    : .35 +
                        .65 *
                            (1 +
                                math.sin((_pulse.value - index * .18) *
                                    math.pi *
                                    2)) /
                            2;
                return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Opacity(
                        opacity: wave,
                        child: const SizedBox(
                            width: 6,
                            height: 6,
                            child: DecoratedBox(
                                decoration: BoxDecoration(
                                    color: FlixieColors.primaryText,
                                    shape: BoxShape.circle)))));
              }))));
}
