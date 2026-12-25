import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

class GuideInstruction extends StatelessWidget {
  const GuideInstruction(this.title, this.description, {super.key});
  final String title, description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Semantics(
        liveRegion: true,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: theme.headlineSmall),
          const SizedBox(height: 8),
          Text(description,
              style: theme.bodyMedium?.copyWith(color: context.colors.light)),
          const SizedBox(height: 16),
        ]));
  }
}

/// The pointer is decorative. Keep the full button hit target and semantics.
class GuideTarget extends StatefulWidget {
  const GuideTarget({super.key, required this.child});
  final Widget child;
  @override
  State<GuideTarget> createState() => _GuideTargetState();
}

class _GuideTargetState extends State<GuideTarget> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(context,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 200));
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Stack(clipBehavior: Clip.none, fit: StackFit.passthrough, children: [
      DecoratedBox(
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: colors.primary.withValues(alpha: .12),
              border: Border.all(
                  color: colors.primaryText,
                  width: 2,
                  strokeAlign: BorderSide.strokeAlignOutside)),
          child:
              Material(type: MaterialType.transparency, child: widget.child)),
      Positioned(
          right: 2,
          bottom: 0,
          child: IgnorePointer(
              child: TweenAnimationBuilder<double>(
            tween: Tween(begin: .5, end: 1),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 420),
            curve: Curves.easeOutBack,
            builder: (_, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(color: colors.primary, width: 3),
                    boxShadow: [
                      BoxShadow(
                          color: colors.primary.withValues(alpha: .32),
                          spreadRadius: 4)
                    ])),
          ))),
    ]);
  }
}
