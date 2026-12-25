import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

/// Equal actions at phone width. Reflow whole buttons when type gets larger.
class InspirationActions extends StatelessWidget {
  const InspirationActions(
      {super.key, required this.children, this.minRowWidth = 276});
  final double minRowWidth;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final scaled =
            box.maxWidth / (MediaQuery.textScalerOf(context).scale(14) / 14);
        final columns = scaled >= minRowWidth ? children.length : 1;
        return Wrap(spacing: 8, runSpacing: 8, children: [
          for (final action in children)
            SizedBox(
                width: (box.maxWidth - (columns - 1) * 8) / columns,
                child: action)
        ]);
      });

  static ButtonStyle style(BuildContext context, {bool primary = false}) =>
      FilledButton.styleFrom(
        minimumSize: const Size(44, 44),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: Theme.of(context)
            .textTheme
            .labelLarge
            ?.copyWith(fontSize: 14, fontWeight: FontWeight.w700),
        backgroundColor: primary
            ? FlixieColors.primaryShade
            : context.colors.surfaceElevated,
        foregroundColor: primary ? Colors.white : context.colors.textPrimary,
      );

  static ButtonStyle link(BuildContext context, {Color? color}) =>
      TextButton.styleFrom(
          minimumSize: const Size(44, 44),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: EdgeInsets.zero,
          foregroundColor: color ?? context.colors.primaryText,
          textStyle: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(fontSize: 13, fontWeight: FontWeight.w700));
}
