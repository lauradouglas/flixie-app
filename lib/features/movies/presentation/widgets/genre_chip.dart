import 'package:flixie_app/app/theme/flixie_pill_style.dart';
import 'package:flixie_app/core/utils/genre_catalogue.dart';
import 'package:flixie_app/core/widgets/genre_icon.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

class GenreChip extends StatelessWidget {
  const GenreChip({
    super.key,
    required this.label,
    this.color,
    this.compact = false,
    this.quiet = false,
  });

  final String label;
  final Color? color;
  final bool compact;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    if (!isVisibleGenre(label)) return const SizedBox.shrink();
    if (quiet) {
      return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(8)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            IconTheme(
                data: IconThemeData(
                    color: FlixiePillStyle.genreColors(
                            label, Theme.of(context).brightness)
                        .$2),
                child: GenreIcon(label, size: 16)),
            const SizedBox(width: 7),
            Flexible(
                child: Text(label,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: context.colors.white))),
          ]));
    }
    return FlixiePill.label(
        colorKey: label,
        avatar: GenreIcon(label),
        label: Text(label),
        compact: compact);
  }
}

/// Shared compact genre presentation for film and show Overview tabs.
class OverviewGenres extends StatelessWidget {
  const OverviewGenres({super.key, required this.genres});
  final Iterable<String> genres;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Genres',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.colors.light)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final genre in genres.where(isVisibleGenre))
              GenreChip(label: genre, quiet: true),
          ]),
        ],
      );
}
