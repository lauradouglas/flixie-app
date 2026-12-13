import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/flixie_pill_style.dart';

/// Shared app pill. Selectable filters, actions and non-interactive labels use
/// the same visual language. Interactive variants retain a 48px touch target.
class FlixiePill extends StatelessWidget {
  const FlixiePill.choice(
      {super.key,
      required this.label,
      required this.selected,
      required this.onSelected,
      this.avatar,
      this.theme,
      this.tooltip,
      this.showCheckmark = true})
      : onPressed = null,
        compact = false,
        _artwork = false,
        _interactive = true,
        colorKey = null,
        onDeleted = null,
        deleteButtonTooltipMessage = null;
  const FlixiePill.filter(
      {super.key,
      required this.label,
      required this.selected,
      required this.onSelected,
      this.avatar,
      this.theme,
      this.tooltip,
      this.showCheckmark = true})
      : onPressed = null,
        compact = false,
        _artwork = false,
        _interactive = true,
        colorKey = null,
        onDeleted = null,
        deleteButtonTooltipMessage = null;
  const FlixiePill.action(
      {super.key,
      required this.label,
      required this.onPressed,
      this.avatar,
      this.theme,
      this.tooltip,
      this.colorKey,
      this.selected = false,
      this.showCheckmark = false})
      : onSelected = null,
        compact = false,
        _artwork = false,
        _interactive = true,
        onDeleted = null,
        deleteButtonTooltipMessage = null;

  /// An artwork option whose contents must grow with system text scaling.
  const FlixiePill.artworkChoice(
      {super.key,
      required this.label,
      required this.selected,
      required this.onSelected,
      this.theme,
      this.tooltip})
      : avatar = null,
        onPressed = null,
        compact = false,
        colorKey = null,
        showCheckmark = false,
        _artwork = true,
        _interactive = true,
        onDeleted = null,
        deleteButtonTooltipMessage = null;

  const FlixiePill.label(
      {super.key,
      required this.label,
      this.avatar,
      this.theme,
      this.tooltip,
      this.compact = true,
      this.colorKey,
      this.selected = false})
      : onSelected = null,
        onPressed = null,
        showCheckmark = false,
        _artwork = false,
        _interactive = false,
        onDeleted = null,
        deleteButtonTooltipMessage = null;

  /// A removable selected item with the native chip delete action.
  const FlixiePill.input(
      {super.key,
      required this.label,
      required this.onDeleted,
      this.avatar,
      this.theme,
      this.tooltip,
      this.deleteButtonTooltipMessage})
      : onSelected = null,
        onPressed = null,
        compact = false,
        colorKey = null,
        selected = false,
        showCheckmark = false,
        _artwork = false,
        _interactive = true;

  final Widget label;

  /// Local presentation overrides for artwork choices and specialised filters.
  final ChipThemeData? theme;

  /// Keep the caller's complete avatar (including its own badge border).
  final Widget? avatar;
  final bool selected, compact, showCheckmark, _interactive, _artwork;
  final ValueChanged<bool>? onSelected;
  final VoidCallback? onPressed, onDeleted;
  final String? deleteButtonTooltipMessage;
  final String? tooltip;

  /// Stable palette key for genre labels and actions.
  final String? colorKey;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final enabled = !_interactive ||
        onSelected != null ||
        onPressed != null ||
        onDeleted != null;
    final tint = colorKey == null
        ? null
        : FlixiePillStyle.genreColors(colorKey!, brightness);
    final color = selected
        ? FlixiePillStyle.selectedText
        : tint?.$2 ?? FlixiePillStyle.foreground(brightness);
    final style = FlixiePillStyle.label(brightness)
        .copyWith(
            color: color,
            fontSize: compact ? 12 : 14,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500)
        .merge(theme?.labelStyle);
    if (_artwork) {
      final shape = (theme?.shape ?? FlixiePillStyle.shape)
          .copyWith(side: theme?.side ?? BorderSide.none);
      final choice = Semantics(
          selected: selected,
          button: true,
          enabled: enabled,
          child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Material(
                  color: selected
                      ? theme?.selectedColor ?? FlixiePillStyle.selectedFill
                      : theme?.backgroundColor ??
                          FlixiePillStyle.fill(brightness),
                  shape: shape,
                  child: InkWell(
                      customBorder: shape,
                      onTap: enabled ? () => onSelected!(!selected) : null,
                      child: Padding(
                          padding: theme?.padding ?? const EdgeInsets.all(8),
                          child:
                              DefaultTextStyle(style: style, child: label))))));
      return tooltip == null
          ? choice
          : Tooltip(message: tooltip!, child: choice);
    }
    return IconTheme.merge(
        data: IconThemeData(
            color: tint?.$2 ?? FlixiePillStyle.iconColor, size: 16),
        child: RawChip(
          iconTheme: IconThemeData(
              color: tint?.$2 ?? FlixiePillStyle.iconColor, size: 16),
          label: DefaultTextStyle(
            style: style,
            softWrap: true,
            overflow: TextOverflow.visible,
            child: label,
          ),
          avatar: avatar,
          tooltip: tooltip,
          selected: selected,
          onSelected: onSelected,
          onPressed: onPressed,
          onDeleted: onDeleted,
          deleteButtonTooltipMessage: deleteButtonTooltipMessage,
          isEnabled: enabled,
          showCheckmark: showCheckmark && avatar == null,
          labelStyle: style,
          checkmarkColor: color,
          backgroundColor: theme?.backgroundColor ??
              tint?.$1 ??
              FlixiePillStyle.fill(brightness),
          disabledColor: FlixiePillStyle.fill(brightness),
          selectedColor: theme?.selectedColor ?? FlixiePillStyle.selectedFill,
          side: theme?.side ?? BorderSide.none,
          shape: theme?.shape ?? FlixiePillStyle.shape,
          elevation: 0,
          pressElevation: 0,
          padding: theme?.padding ??
              EdgeInsets.symmetric(
                  horizontal: compact ? 5 : 8, vertical: compact ? 1 : 5),
          labelPadding:
              theme?.labelPadding ?? const EdgeInsets.symmetric(horizontal: 5),
          materialTapTargetSize: _interactive
              ? MaterialTapTargetSize.padded
              : MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.standard,
        ));
  }
}
