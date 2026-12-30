import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';
import 'package:flixie_app/features/saved_for_us/presentation/widgets/save_for_us_sheet.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watch_soon_button.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Secondary actions under Rate & log and Saved on a film.
class MovieWatchlistActions extends StatelessWidget {
  const MovieWatchlistActions({
    super.key,
    required this.movie,
    required this.saved,
    required this.enabled,
    required this.ensureSaved,
  });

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
    final actions = [
      if (canShare)
        SaveForUsAction(
          MovieShort(
              id: movie.id,
              name: movie.title,
              poster: movie.posterPath,
              releaseDate: movie.releaseDate),
          enabled: enabled,
          ensureSaved: ensureSaved,
        ),
      if (saved && hasPriority) WatchSoonButton(movie: movie),
    ];
    if (actions.isEmpty) return const SizedBox.shrink();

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
      child: LayoutBuilder(builder: (context, constraints) {
        // Reserve space for the longer "Watching soon" label before a tap.
        final labelSize = MediaQuery.textScalerOf(context).scale(14);
        if (actions.length == 1 || constraints.maxWidth < 88 + labelSize * 15) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: actions);
        }
        // Match the columns of MovieWatchActions above.
        return Row(children: [
          Expanded(flex: 10, child: actions.first),
          const SizedBox(width: 10),
          Expanded(flex: 9, child: actions.last),
        ]);
      }),
    );
  }
}
