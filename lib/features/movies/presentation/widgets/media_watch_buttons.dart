import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Shared primary action and independent Watchlist toggle on title pages.
class MediaWatchButtons extends StatelessWidget {
  const MediaWatchButtons({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.saved,
    required this.saving,
    required this.onWatchlist,
    this.episodeNumber,
    this.semanticLabel,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed, onWatchlist;
  final bool saved, saving;
  final int? episodeNumber;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      minimumSize: const Size(0, 52),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: Theme.of(context)
          .textTheme
          .labelLarge
          ?.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
    );
    final watchlist = Semantics(
      toggled: saved,
      hint: saved ? 'Remove from watchlist' : 'Add to watchlist',
      child: OutlinedButton.icon(
        style: style,
        onPressed: saving ? null : onWatchlist,
        icon: saving
            ? const SizedBox.square(
                dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(
                saved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                color: context.colors.warning,
                size: 20),
        label: Text(saved ? 'Saved' : 'Watchlist'),
      ),
    );

    return LayoutBuilder(builder: (context, constraints) {
      final labelSize = MediaQuery.textScalerOf(context).scale(15);
      final stacked = constraints.maxWidth < 116 + labelSize * 11;
      final compactEpisode = episodeNumber != null &&
          !stacked &&
          constraints.maxWidth < 114 + labelSize * 14;
      final primary = FilledButton.icon(
        key: episodeNumber == null ? null : const ValueKey('show-mark-next'),
        style: style,
        onPressed: onPressed,
        icon: Icon(icon, size: 21),
        label: Text(
            compactEpisode && onPressed != null ? 'Log E$episodeNumber' : label,
            semanticsLabel: semanticLabel,
            textAlign: TextAlign.center),
      );
      if (stacked) {
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [primary, const SizedBox(height: 10), watchlist]);
      }
      return Row(children: [
        Expanded(flex: episodeNumber == null ? 10 : 12, child: primary),
        const SizedBox(width: 10),
        Expanded(flex: 9, child: watchlist),
      ]);
    });
  }
}
