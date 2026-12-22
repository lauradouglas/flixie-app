import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

/// Older servers only supply the count with the reviews. Defer that fallback
/// until the tab strip is visible, including inside the horizontal TV tabs.
class ReviewCountLabel extends StatefulWidget {
  const ReviewCountLabel(
      {super.key, required this.count, this.style, this.onVisible});
  final VoidCallback? onVisible;
  final int? count;
  final TextStyle? style;
  static String format(int count) => count >= 1000 ? '1k+' : '$count';

  @override
  State<ReviewCountLabel> createState() => _ReviewCountLabelState();
}

class _ReviewCountLabelState extends State<ReviewCountLabel> {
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
  void didUpdateWidget(ReviewCountLabel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.onVisible != widget.onVisible) _listen();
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
  Widget build(BuildContext context) {
    final count = widget.count;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 5,
      runSpacing: 3,
      children: [
        Text('Reviews', textAlign: TextAlign.center, style: widget.style),
        if (count != null)
          Semantics(
            label: '$count reviews',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: FlixieColors.primary.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(ReviewCountLabel.format(count),
                  style: TextStyle(
                      color: context.colors.primaryText,
                      fontSize: 10,
                      fontWeight: FontWeight.w700),
                  maxLines: 1),
            ),
          ),
      ],
    );
  }
}
