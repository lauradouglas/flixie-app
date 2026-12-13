import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

class PickChoiceTile extends StatelessWidget {
  const PickChoiceTile(
      {super.key,
      required this.label,
      required this.selected,
      required this.onTap,
      this.icon,
      this.subtitle,
      this.iconColor,
      this.compact = false,
      this.outlineSelection = false});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? iconColor;
  final bool compact;
  final bool outlineSelection;
  final String? subtitle;
  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected && !outlineSelection
              ? const Color(0xffb694f5)
              : context.colors.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                  color: selected
                      ? const Color(0xffb694f5)
                      : context.colors.tabBarBorder)),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Container(
                constraints: BoxConstraints(minHeight: compact ? 44 : 64),
                padding: EdgeInsets.symmetric(
                    horizontal: compact ? 10 : 12, vertical: compact ? 10 : 14),
                child: Row(children: [
                  if (icon != null) ...[
                    Icon(icon,
                        size: compact ? 20 : 24,
                        color: selected && !outlineSelection
                            ? const Color(0xff161124)
                            : iconColor ?? context.colors.secondary),
                    const SizedBox(width: 12)
                  ],
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(label,
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected && !outlineSelection
                                    ? const Color(0xff161124)
                                    : Theme.of(context).colorScheme.onSurface)),
                        if (subtitle != null) ...[
                          const SizedBox(height: 4),
                          Text(subtitle!,
                              style: TextStyle(
                                  fontSize: 14,
                                  height: 1.5,
                                  color: selected && !outlineSelection
                                      ? const Color(0xff35284c)
                                      : context.colors.medium))
                        ],
                      ])),
                ])),
          ),
        ),
      );
}
