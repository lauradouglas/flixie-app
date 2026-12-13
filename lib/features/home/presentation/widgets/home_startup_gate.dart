import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/startup_trace.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';
import 'package:flixie_app/core/widgets/startup_projection.dart';

/// Carries the launch wordmark into the real header, independently of requests.
/// The root overlay covers the navigation shell during this one transition.
class HomeStartupGate extends StatefulWidget {
  const HomeStartupGate({
    super.key,
    required this.child,
    this.wordmarkKey,
    this.onRevealed,
    this.onCompleted,
  });

  final Widget child;
  final GlobalKey? wordmarkKey;
  final VoidCallback? onRevealed;
  final VoidCallback? onCompleted;

  @override
  State<HomeStartupGate> createState() => _HomeStartupGateState();
}

class _HomeStartupGateState extends State<HomeStartupGate>
    with SingleTickerProviderStateMixin {
  final _overlay = OverlayPortalController();
  final _overlayKey = GlobalKey();
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 580),
  )..addStatusListener((status) {
      if (status == AnimationStatus.completed) _complete();
    });
  Rect? _destination;
  bool _scheduled = false, _revealed = false, _completed = false;
  bool _reduced = false;
  bool _projectionLaunch = false;
  GoRouter? _router;

  bool get _active =>
      TickerMode.valuesOf(context).enabled &&
      (_router == null ||
          _router!.routerDelegate.currentConfiguration.uri.path == '/') &&
      (ModalRoute.isCurrentOf(context) ?? true);

  @override
  void initState() {
    super.initState();
    _overlay.show();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.maybeOf(context);
    if (!identical(router, _router)) {
      _router?.routerDelegate.removeListener(_routeChanged);
      _router = router;
      _router?.routerDelegate.addListener(_routeChanged);
    }
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_completed) return;
    _projectionLaunch = StartupProjectionScope.contains(context);
    if (_projectionLaunch) {
      _overlay.hide();
      if (!_scheduled) {
        _scheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _complete();
        });
      }
      return;
    }
    if (!_active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _complete();
      });
    } else if (!_scheduled) {
      _scheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _completed) return;
        _reveal();
        // Mount Home sections beneath the opaque launch frame, then measure
        // the real header after layout, including system and tablet insets.
        WidgetsBinding.instance.addPostFrameCallback((_) => _begin());
        WidgetsBinding.instance.ensureVisualUpdate();
      });
    } else if (_reduced && _motion.isAnimating) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _complete();
      });
    }
  }

  void _reveal() {
    if (_revealed) return;
    _revealed = true;
    StartupTrace.mark('home.revealed');
    widget.onRevealed?.call();
  }

  void _routeChanged() {
    if (_completed || _active) return;
    // A branch Navigator can remain current while a root deep link opens above
    // it. Withdraw the root overlay before that destination paints.
    _overlay.hide();
    _motion.stop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _complete();
    });
  }

  void _begin() {
    if (!mounted || _completed) return;
    if (!_active) return _complete();
    final target = widget.wordmarkKey?.currentContext?.findRenderObject();
    final overlay = _overlayKey.currentContext?.findRenderObject();
    if (target is RenderBox &&
        target.hasSize &&
        overlay is RenderBox &&
        overlay.hasSize) {
      _destination = (target.localToGlobal(Offset.zero) -
              overlay.localToGlobal(Offset.zero)) &
          target.size;
    }
    _motion.duration =
        Duration(milliseconds: _reduced || _destination == null ? 160 : 580);
    StartupTrace.mark('home.handoff.start');
    _motion.forward();
  }

  void _complete() {
    if (_completed) return;
    _completed = true;
    _motion.stop();
    _overlay.hide();
    _reveal();
    widget.onCompleted?.call();
    StartupTrace.mark('home.handoff.complete');
    setState(() {});
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_routeChanged);
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = _active;
    final light = Theme.of(context).brightness == Brightness.light;
    final background = context.colors.background;
    return OverlayPortal(
      overlayLocation: OverlayChildLocation.rootOverlay,
      controller: _overlay,
      overlayChildBuilder: (_) => !active || _completed || _projectionLaunch
          ? const SizedBox.shrink()
          : Positioned.fill(
              child: ExcludeSemantics(
                child: LayoutBuilder(
                    key: _overlayKey,
                    builder: (context, box) => AnimatedBuilder(
                        animation: _motion,
                        builder: (context, _) {
                          final value = _motion.value;
                          final movement = Curves.easeOutQuart.transform(value);
                          final fade = const Interval(.08, .80,
                                  curve: Curves.easeOutCubic)
                              .transform(value);
                          final width = math.min(StartupWordmark.launchWidth,
                              math.max(0.0, box.maxWidth - 48));
                          final start = Rect.fromCenter(
                              center:
                                  Offset(box.maxWidth / 2, box.maxHeight / 2),
                              width: width,
                              height: width / StartupWordmark.aspectRatio);
                          final spatial = !_reduced && _destination != null;
                          final rect = spatial
                              ? Rect.lerp(start, _destination, movement)!
                              : start;
                          final logoFade = spatial
                              ? 1.0
                              : 1 - const Interval(0, .65).transform(value);
                          final colour = light && spatial ? movement : 0.0;
                          return AnnotatedRegion<SystemUiOverlayStyle>(
                              value: (light && movement > .55
                                      ? SystemUiOverlayStyle.dark
                                      : SystemUiOverlayStyle.light)
                                  .copyWith(statusBarColor: Colors.transparent),
                              child: Stack(fit: StackFit.expand, children: [
                                ColoredBox(
                                    color: Color.lerp(FlixieColors.background,
                                            background, light ? movement : 0)!
                                        .withValues(alpha: 1 - fade)),
                                Positioned.fromRect(
                                    rect: rect,
                                    child: Opacity(
                                        opacity: logoFade,
                                        child: FittedBox(
                                            child: Stack(children: [
                                          Opacity(
                                              opacity: 1 - colour,
                                              child: const StartupWordmark(
                                                  brightness: Brightness.dark)),
                                          if (light)
                                            Opacity(
                                                opacity: colour,
                                                child: const StartupWordmark(
                                                    brightness:
                                                        Brightness.light)),
                                        ])))),
                              ]));
                        })),
              ),
            ),
      child: IgnorePointer(
        ignoring: active && !_completed && !_projectionLaunch,
        child: ExcludeSemantics(
            excluding: active && !_completed && !_projectionLaunch,
            child: widget.child),
      ),
    );
  }
}
