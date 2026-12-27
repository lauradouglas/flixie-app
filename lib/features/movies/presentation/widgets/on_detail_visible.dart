import 'package:flutter/material.dart';

/// Start optional detail work when this section enters the vertical viewport.
/// A new key resets visibility for the next title or refresh.
class OnDetailVisible extends StatefulWidget {
  const OnDetailVisible(
      {super.key, required this.onVisible, required this.child});

  final VoidCallback? onVisible;
  final Widget child;

  @override
  State<OnDetailVisible> createState() => _OnDetailVisibleState();
}

class _OnDetailVisibleState extends State<OnDetailVisible> {
  ScrollPosition? _position;
  bool _scheduled = false;
  bool _seen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _listen();
  }

  void _listen() {
    _position?.removeListener(_scheduleCheck);
    if (_seen || widget.onVisible == null) return;
    _position = Scrollable.maybeOf(context, axis: Axis.vertical)?.position;
    _position?.addListener(_scheduleCheck);
    _scheduleCheck();
  }

  @override
  void didUpdateWidget(OnDetailVisible oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.onVisible != widget.onVisible) _listen();
    _scheduleCheck();
  }

  void _scheduleCheck() {
    if (_seen || _scheduled || widget.onVisible == null) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted || widget.onVisible == null) return;
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      final top = box.localToGlobal(Offset.zero).dy;
      if (top >= MediaQuery.sizeOf(context).height ||
          top + box.size.height <= 0) {
        return;
      }
      _seen = true;
      _position?.removeListener(_scheduleCheck);
      widget.onVisible?.call();
    });
  }

  @override
  void dispose() {
    _position?.removeListener(_scheduleCheck);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Mount an optional detail section once, on its first appearance.
class DetailWhenVisible extends StatefulWidget {
  const DetailWhenVisible({super.key, required this.child});
  final Widget child;
  @override
  State<DetailWhenVisible> createState() => _DetailWhenVisibleState();
}

class _DetailWhenVisibleState extends State<DetailWhenVisible> {
  bool _shown = false;
  @override
  Widget build(BuildContext context) => _shown
      ? widget.child
      : OnDetailVisible(
          onVisible: () => setState(() => _shown = true),
          child: const SizedBox.shrink());
}
