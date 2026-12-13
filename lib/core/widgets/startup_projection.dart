import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'startup_wordmark.dart';
import 'startup_loading_dots.dart';

/// Shared geometry for the OS launch frame and the approved projection intro.
class StartupProjectionFrame extends StatelessWidget {
  const StartupProjectionFrame(
      {super.key,
      this.progress = 1,
      this.showLoading = false,
      this.loadingLabel = 'Loading Home'});

  static const iconAsset = 'assets/icon/flixie_f_transparent.png';
  static const initialIconSize = 88.0;
  static const finalIconSize = 170.0;
  static const iconCenterOffset = -45.0;
  static const wordmarkTopOffset = 40.0;
  static const wordmarkWidth = 180.0;
  final double progress;
  final bool showLoading;
  final String loadingLabel;

  static double _phase(double value, double from, double to) =>
      ((value - from) / (to - from)).clamp(0.0, 1.0);
  static double _smooth(double value) => value * value * (3 - 2 * value);

  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.0, 1.0);
    final light = _phase(p, .02, .40);
    final size =
        initialIconSize + (finalIconSize - initialIconSize) * _smooth(light);
    final envelope = math.pow(math.sin(math.pi * light), 2).toDouble();
    Widget icon = Image.asset(iconAsset,
        fit: BoxFit.contain, gaplessPlayback: true, excludeFromSemantics: true);
    if (light > 0 && light < 1) {
      final beam = -100 + 456 * _smooth(light);
      icon = ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (r) => ui.Gradient.linear(
          Offset((beam - 80) / 256 * r.width, 0),
          Offset((beam + 80) / 256 * r.width, r.height / 2),
          [
            FlixieColors.background.withValues(alpha: .44 * envelope),
            Colors.transparent,
            Colors.white.withValues(alpha: .20 * envelope),
            Colors.transparent,
            FlixieColors.background.withValues(alpha: .44 * envelope),
          ],
          const [0, .40, .55, .70, 1],
        ),
        child: icon,
      );
    }
    final reveal = _phase(p, .40, .94);
    Widget wordmark = const StartupWordmark(
        width: wordmarkWidth, brightness: Brightness.dark);
    if (reveal > 0 && reveal < 1) {
      final edge = -80 + 520 * _smooth(reveal);
      final strength = math.pow(math.sin(math.pi * reveal), 2).toDouble();
      wordmark = ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => ui.Gradient.linear(
            Offset((edge - 64) / 360 * r.width, 0),
            Offset((edge + 16) / 360 * r.width, 32 / 147 * r.height),
            [Colors.white, Colors.transparent]),
        child: ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (r) => ui.Gradient.linear(
            Offset((edge - 140) / 360 * r.width, 0),
            Offset((edge + 20) / 360 * r.width, 50 / 147 * r.height),
            [
              FlixieColors.background.withValues(alpha: .32 * strength),
              Colors.white.withValues(alpha: .08 * strength),
              Colors.white.withValues(alpha: .30 * strength),
              FlixieColors.background.withValues(alpha: .20 * strength),
            ],
            const [0, .62, .84, 1],
          ),
          child: wordmark,
        ),
      );
    }
    return Semantics(
      label: showLoading ? 'Flixie. $loadingLabel' : 'Flixie',
      liveRegion: showLoading,
      image: true,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: LayoutBuilder(
              builder: (context, box) => Stack(children: [
                    Positioned(
                        key: const ValueKey('startup-projection-icon'),
                        left: (box.maxWidth - size) / 2,
                        top: box.maxHeight / 2 + iconCenterOffset - size / 2,
                        width: size,
                        height: size,
                        child: icon),
                    Positioned(
                        key: const ValueKey('startup-projection-wordmark'),
                        left: (box.maxWidth - wordmarkWidth) / 2,
                        top: box.maxHeight / 2 + wordmarkTopOffset,
                        width: wordmarkWidth,
                        height: wordmarkWidth / StartupWordmark.aspectRatio,
                        child: Opacity(
                            opacity: reveal == 0 ? 0 : 1, child: wordmark)),
                    if (showLoading)
                      Positioned(
                          left: 0,
                          right: 0,
                          top: box.maxHeight / 2 +
                              wordmarkTopOffset +
                              wordmarkWidth / StartupWordmark.aspectRatio +
                              20,
                          child: Center(
                              child: Opacity(
                                  opacity: reveal,
                                  child: const StartupLoadingDots()))),
                  ])),
        ),
      ),
    );
  }
}

/// Presence suppresses the older Home-only flight, including later Home mounts.
class StartupProjectionScope extends InheritedWidget {
  const StartupProjectionScope(
      {super.key,
      required super.child,
      this.onHomePreparation,
      this.covering = false});
  final void Function(Future<bool>)? onHomePreparation;
  final bool covering;
  static StartupProjectionScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StartupProjectionScope>();
  static bool contains(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StartupProjectionScope>() !=
      null;
  @override
  bool updateShouldNotify(StartupProjectionScope oldWidget) =>
      covering != oldWidget.covering;
}

/// One cold-launch intro above the real router; requests run underneath it.
/// Home can prepare its first viewport behind a bounded loading cover.
/// Recovery and direct destinations can interrupt it immediately.
class StartupProjectionGate extends StatefulWidget {
  const StartupProjectionGate(
      {super.key, required this.child, this.router, this.interrupt = false});
  final Widget child;
  final GoRouter? router;
  final bool interrupt;
  @override
  State<StartupProjectionGate> createState() => _StartupProjectionGateState();
}

class _StartupProjectionGateState extends State<StartupProjectionGate>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final _intro =
      AnimationController(vsync: this, duration: const Duration(seconds: 2))
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted && !_dismissed) {
            _tryExit();
          }
        });
  late final _exit = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 160))
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _dismissed = true);
      }
    });
  bool _dismissed = false, _reduced = false, _foreground = true;
  bool _homeRegistered = false, _homePrepared = false, _timedOut = false;
  int _preparation = 0;
  Timer? _deadline;

  bool get _expectsHome {
    final path = widget.router?.routerDelegate.currentConfiguration.uri.path;
    return path != null && const {'', '/', '/splash'}.contains(path);
  }

  bool get _waitingForHome =>
      !_timedOut &&
      (widget.router == null ? _homeRegistered : _expectsHome) &&
      !_homePrepared;

  void _refreshAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _prepareHome(Future<bool> ready) {
    if (_dismissed) return;
    final preparation = ++_preparation;
    _homeRegistered = true;
    _homePrepared = false;
    _refreshAfterFrame();
    ready.then((prepared) {
      if (!mounted || _dismissed || preparation != _preparation) return;
      setState(() => _homePrepared = prepared);
      _tryExit();
    }, onError: (Object _, StackTrace __) {
      // The bounded cover must never turn a request failure into a stuck app.
      if (mounted && !_dismissed && preparation == _preparation) _tryExit();
    });
  }

  void _tryExit() {
    if (!mounted || _dismissed || !_intro.isCompleted || _waitingForHome) {
      return;
    }
    if (_reduced) {
      _dismissed = true;
      _deadline?.cancel();
      _refreshAfterFrame();
    } else if (_foreground && TickerMode.valuesOf(context).enabled) {
      _exit.forward();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground = WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    widget.router?.routerDelegate.addListener(_routeChanged);
    _deadline = Timer(const Duration(seconds: 4), () {
      if (!mounted || _dismissed) return;
      _timedOut = true;
      _tryExit();
    });
  }

  bool get _directDestination {
    final path = widget.router?.routerDelegate.currentConfiguration.uri.path;
    return path != null &&
        !const {
          '',
          '/',
          '/splash',
          '/welcome',
          '/onboarding',
          '/auth/login',
          '/auth/signup',
          '/getting-started',
          '/why-flixie',
        }.contains(path);
  }

  void _routeChanged() {
    if (_dismissed) return;
    if (!_directDestination) {
      _tryExit();
      return;
    }
    _intro.stop();
    _exit.stop();
    _dismissed = true;
    // Initial route parsing can notify while the Router child is mounting.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _syncMotion() {
    if (_dismissed) return;
    if (widget.interrupt || _directDestination) {
      _dismissed = true;
      _intro.stop();
      _exit.stop();
    } else if (_reduced) {
      _intro.value = 1;
      _tryExit();
    } else if (!_foreground || !TickerMode.valuesOf(context).enabled) {
      _intro.stop();
      _exit.stop();
    } else if (_intro.isCompleted) {
      _tryExit();
    } else {
      _intro.forward();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    _syncMotion();
  }

  @override
  void didUpdateWidget(StartupProjectionGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.router != widget.router) {
      oldWidget.router?.routerDelegate.removeListener(_routeChanged);
      widget.router?.routerDelegate.addListener(_routeChanged);
    }
    _syncMotion();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncMotion();
  }

  @override
  void dispose() {
    widget.router?.routerDelegate.removeListener(_routeChanged);
    _deadline?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _intro.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => StartupProjectionScope(
        covering: !_dismissed,
        onHomePreparation: _prepareHome,
        child: Stack(fit: StackFit.expand, children: [
          ExcludeSemantics(
              excluding: !_dismissed,
              child: IgnorePointer(ignoring: !_dismissed, child: widget.child)),
          if (!_dismissed)
            Positioned.fill(
                child: AnimatedBuilder(
              animation: Listenable.merge([_intro, _exit]),
              builder: (context, _) => AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle.light.copyWith(
                    statusBarColor: Colors.transparent,
                    systemNavigationBarColor: FlixieColors.background),
                child: Opacity(
                    opacity: 1 - _exit.value,
                    child: ColoredBox(
                        color: FlixieColors.background,
                        child: StartupProjectionFrame(
                            progress: _intro.value,
                            showLoading: _waitingForHome))),
              ),
            )),
        ]),
      );
}
