import 'package:flixie_app/l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

/// Consistent, theme-aware actions for movie and show details.
class MediaDetailAction extends StatelessWidget {
  const MediaDetailAction(
      {super.key,
      required this.icon,
      required this.label,
      this.badge,
      this.compact = false,
      this.mutedLabel = false,
      required this.isActive,
      required this.isLoading,
      required this.onTap});
  final IconData icon;
  final String label;
  final String? badge;
  final bool isActive, isLoading;
  final bool compact, mutedLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final toggle = label == context.l10n.favourite || label == 'Watchlist';
    final selected = isActive;
    final light = Theme.of(context).brightness == Brightness.light;
    final foreground = label == context.l10n.favourite
        ? context.colors.danger
        : switch (label) {
            'Watchlist' => context.colors.warning,
            'List' || 'Save for us' => context.colors.primaryText,
            'Plan' => context.colors.secondary,
            'Rate show' when selected => context.colors.warning,
            'Rate' ||
            'Rate show' ||
            'Share' =>
              light ? const Color(0xFF16658C) : const Color(0xFF5599FF),
            _ => context.colors.warning,
          };
    return Semantics(
      button: true,
      toggled: toggle ? isActive : null,
      label: label,
      child: Tooltip(
          message: label,
          child: InkWell(
            onTap: isLoading ? null : onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: 3, vertical: compact ? 4 : 6),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                      width: 40,
                      height: compact ? 26 : 40,
                      decoration: BoxDecoration(
                          color: foreground.withValues(
                              alpha: compact
                                  ? 0
                                  : selected
                                      ? .18
                                      : .08),
                          borderRadius: BorderRadius.circular(12)),
                      alignment: Alignment.center,
                      child: isLoading
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: foreground))
                          : Icon(icon, size: 22, color: foreground)),
                  SizedBox(height: compact ? 3 : 6),
                  Text(badge ?? label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: mutedLabel && !selected
                              ? context.colors.light
                              : foreground,
                          fontSize: 12,
                          height: 1.2,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w500)),
                ])),
          )),
    );
  }
}
