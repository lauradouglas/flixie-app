import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'flixie_phone_navigation.dart';

/// Native iOS material with an explicit fallback for older OS/app binaries.
class IosGlassNavigation extends StatefulWidget {
  const IosGlassNavigation(
      {super.key,
      required this.selectedIndex,
      required this.guest,
      required this.unread,
      required this.onSelected,
      this.fallback,
      this.compact = false});
  final int selectedIndex;
  final bool guest;
  final int unread;
  final ValueChanged<int> onSelected;
  final Widget? fallback;
  final bool compact;

  @override
  State<IosGlassNavigation> createState() => _IosGlassNavigationState();
}

class _IosGlassNavigationState extends State<IosGlassNavigation> {
  bool _supported = false;
  MethodChannel? _channel;
  Map<String, Object> get _configuration => {
        'selected': widget.selectedIndex,
        'guest': widget.guest,
        'unread': widget.unread,
        'compact': widget.compact,
        'dark': Theme.of(context).brightness == Brightness.dark,
        'selectedBackground': context.colors.surfaceElevated.toARGB32(),
        'selectedForeground': context.colors.textPrimary.toARGB32(),
      };

  @override
  void initState() {
    super.initState();
    _checkAvailability();
  }

  Future<void> _checkAvailability() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      final supported = await const MethodChannel('flixie/glass-availability')
              .invokeMethod<bool>('available') ??
          false;
      if (mounted) setState(() => _supported = supported);
    } on PlatformException {
      // Keep navigation usable with an older native host.
    } on MissingPluginException {
      // Older native binaries retain the Flutter navigation.
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _channel?.invokeMethod<void>('update', _configuration);
  }

  @override
  void didUpdateWidget(covariant IosGlassNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex ||
        oldWidget.guest != widget.guest ||
        oldWidget.unread != widget.unread ||
        oldWidget.compact != widget.compact) {
      _channel?.invokeMethod<void>('update', _configuration);
    }
  }

  void _detachChannel() {
    _channel?.setMethodCallHandler(null);
    _channel = null;
  }

  @override
  void dispose() {
    _detachChannel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final adaptiveBar = FlixiePhoneNavigation(
      selectedIndex: widget.selectedIndex,
      guest: widget.guest,
      unread: widget.unread,
      onSelected: widget.onSelected,
    );
    if (!_supported) return widget.fallback ?? adaptiveBar;

    // UIKit uses equal slots, fixed 11pt titles and 5pt insets with 2pt gaps.
    // Switch before a title can wrap, even when scrolling has hidden its text.
    return SafeArea(
      top: false,
      bottom: false,
      child: LayoutBuilder(builder: (context, constraints) {
        final expandedWidth = (constraints.maxWidth - 40).clamp(0.0, 420.0);
        final count = widget.guest ? 3 : 5;
        final slot = (expandedWidth - 10 - 2 * (count - 1)) / count;
        if (MediaQuery.textScalerOf(context).scale(12) != 12 ||
            MediaQuery.boldTextOf(context) ||
            slot < (widget.guest ? 44 : 56)) {
          _detachChannel();
          return adaptiveBar;
        }
        return Padding(
            padding: EdgeInsets.only(
                top: 4,
                bottom: (MediaQuery.viewPaddingOf(context).bottom - 12)
                    .clamp(8.0, 24.0)),
            child: _nativeBar(context, constraints, expandedWidth));
      }),
    );
  }

  Widget _nativeBar(
      BuildContext context, BoxConstraints constraints, double expandedWidth) {
    final compactWidth = (constraints.maxWidth * .76)
        .clamp(widget.guest ? 168.0 : 250.0, 360.0)
        .clamp(0.0, expandedWidth);
    return Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: widget.compact ? compactWidth : expandedWidth,
          height: widget.compact ? 46 : 58,
          child: UiKitView(
            viewType: 'flixie/glass-navigation',
            creationParams: _configuration,
            creationParamsCodec: const StandardMessageCodec(),
            onPlatformViewCreated: (id) {
              if (!mounted) return;
              _detachChannel();
              _channel = MethodChannel('flixie/glass-navigation/$id');
              _channel!.setMethodCallHandler((call) async {
                if (call.method == 'select' && call.arguments is int) {
                  final index = call.arguments as int;
                  if (index >= 0 && index < (widget.guest ? 3 : 5)) {
                    widget.onSelected(index);
                  }
                }
              });
              _channel!.invokeMethod<void>('update', _configuration);
            },
          )),
    );
  }
}

/// Compacts only for deliberate vertical page scrolling, never carousels.
class GlassNavigationScrollController extends ValueNotifier<bool> {
  GlassNavigationScrollController() : super(false);
  ScrollDirection _direction = ScrollDirection.idle;

  void reset() {
    _direction = ScrollDirection.idle;
    value = false;
  }

  bool handleNotification(ScrollNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }
    if (notification is UserScrollNotification) {
      _direction = notification.direction;
    }
    if (notification.metrics.pixels <= 20) {
      value = false;
    } else if (_direction != ScrollDirection.idle) {
      // Use intended user direction; iOS's elastic rebound must not expand it.
      value = _direction == ScrollDirection.reverse;
    }
    return false;
  }
}
