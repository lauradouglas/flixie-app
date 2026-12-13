import 'package:flutter/material.dart';

/// A section replaces its placeholder in place; refreshes retain mounted content.
class HomeContentReveal extends StatelessWidget {
  const HomeContentReveal(
      {super.key, required this.phase, required this.child});
  final String phase;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topCenter,
          children: [
            ...previous,
            if (current != null) current,
          ],
        ),
        child: KeyedSubtree(key: ValueKey(phase), child: child),
      ),
    );
  }
}
