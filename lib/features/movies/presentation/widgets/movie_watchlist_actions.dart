import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';
import 'package:flixie_app/features/saved_for_us/presentation/widgets/save_for_us_sheet.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watch_soon_button.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'media_detail_action.dart';

/// Secondary actions under Rate & log and Saved on a film.
class MovieWatchlistActions extends StatelessWidget {
  const MovieWatchlistActions({
    super.key,
    required this.movie,
    required this.saved,
    required this.enabled,
    required this.ensureSaved,
    this.shortcuts = const [],
  });

  final List<Widget> shortcuts;
  final WatchlistMovieDetails movie;
  final bool saved;
  final bool enabled;
  final Future<bool> Function() ensureSaved;

  @override
  Widget build(BuildContext context) {
    final canShare = context.select<SavedForUsController?, bool>(
        (controller) => controller?.owner != null);
    final hasPriority = context
        .select<WatchSoonController?, bool>((controller) => controller != null);
    final media = MovieShort(
        id: movie.id,
        name: movie.title,
        poster: movie.posterPath,
        releaseDate: movie.releaseDate);
    return LayoutBuilder(builder: (context, constraints) {
      final scaler = MediaQuery.textScalerOf(context);
      final inline = canShare &&
          !saved &&
          shortcuts.isNotEmpty &&
          constraints.maxWidth >= 26 * scaler.scale(12);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if ((canShare && !inline) || (saved && hasPriority))
          _watchlistRow(
              context,
              [
                if (canShare && !inline)
                  SaveForUsAction(media,
                      enabled: enabled, ensureSaved: ensureSaved),
                if (saved && hasPriority) WatchSoonButton(movie: movie),
              ],
              constraints.maxWidth >= 88 + scaler.scale(14) * 15),
        if (shortcuts.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ...shortcuts,
            if (inline)
              Expanded(
                  flex: 2,
                  child: MediaDetailAction(
                    compact: true,
                    mutedLabel: true,
                    label: 'Save for us',
                    icon: Icons.people_alt_outlined,
                    isActive: false,
                    isLoading: false,
                    // The share button moves when saving. Use the stable parent
                    // context so the picker still opens after the save completes.
                    onTap: enabled
                        ? () => showSaveForUs(context, media,
                            ensureSaved: ensureSaved)
                        : null,
                  )),
          ]),
        ]
      ]);
    });
  }

  Widget _watchlistRow(BuildContext context, List<Widget> actions, bool fits) {
    final style = TextButton.styleFrom(
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      textStyle: Theme.of(context)
          .textTheme
          .labelLarge
          ?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
    );
    return TextButtonTheme(
      data: TextButtonThemeData(
          style: style.merge(TextButtonTheme.of(context).style)),
      child: actions.length == 1 || !fits
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch, children: actions)
          : Row(children: [
              Expanded(flex: 10, child: actions.first),
              const SizedBox(width: 10),
              Expanded(flex: 9, child: actions.last),
            ]),
    );
  }
}
