import 'dart:ui';
import 'package:flutter/material.dart';

/// Consistent controls with contrast over both light and dark hero artwork.
class MediaHeroIconButton extends StatelessWidget {
  const MediaHeroIconButton(
      {super.key,
      required this.icon,
      required this.label,
      required this.onPressed,
      this.color = Colors.white});
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: 44,
        child: ClipOval(
            child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: IconButton(
            tooltip: label,
            onPressed: onPressed,
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xC4121420),
              foregroundColor: color,
              shape: const CircleBorder(),
              padding: const EdgeInsets.all(10),
            ),
            icon: Icon(icon, size: 21, color: color),
          ),
        )),
      );
}
