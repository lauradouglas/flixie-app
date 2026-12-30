import 'package:flixie_app/features/home/presentation/widgets/home_watch_options.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/watchlist/data/guest_watchlist_store.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_title.dart';

Future<void> showGuestCatalogue(
  BuildContext context, {
  required String heading,
  bool showRatings = false,
  required List<MovieShort> movies,
  required ValueChanged<MovieShort> onDetails,
  required ValueChanged<MovieShort> onSave,
  required ValueChanged<MovieShort> onTrailer,
}) =>
    showHomeTitleSheet(context, heading, (sheet) {
      void select(MovieShort movie, ValueChanged<MovieShort> action) {
        Navigator.pop(sheet);
        action(movie);
      }

      return ListenableBuilder(
          listenable: GuestWatchlistStore.instance,
          builder: (_, __) {
            final saved = GuestWatchlistStore.instance.homeKeys;
            return Column(children: [
              for (final (index, movie) in movies.indexed) ...[
                if (index > 0) const Divider(height: 24),
                Row(children: [
                  Expanded(
                      child: Semantics(
                          button: true,
                          child: InkWell(
                              onTap: () => select(movie, onDetails),
                              child: Row(children: [
                                SizedBox(width: 60, child: HomePoster(movie)),
                                const SizedBox(width: 12),
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                      Text(movie.name,
                                          style: const TextStyle(
                                              fontSize: 16,
                                              height: 1.3,
                                              fontWeight: FontWeight.w800)),
                                      const SizedBox(height: 6),
                                      HomeTitleMetadata(movie),
                                      if (showRatings) CinemaRating(movie),
                                    ])),
                              ])))),
                  Column(children: [
                    IconButton(
                        tooltip: saved.contains(movie.homeKey)
                            ? 'Remove ${movie.name} from watchlist'
                            : 'Save ${movie.name}',
                        onPressed: () => onSave(movie),
                        icon: Icon(
                            saved.contains(movie.homeKey)
                                ? Icons.bookmark_added
                                : Icons.bookmark_add_outlined,
                            color: context.colors.primaryText)),
                    if (movie.trailer?.key?.trim().isNotEmpty == true)
                      IconButton(
                          tooltip: 'Play ${movie.name} trailer',
                          onPressed: () => select(movie, onTrailer),
                          icon: const Icon(Icons.play_circle_outline)),
                  ]),
                ]),
              ]
            ]);
          });
    });
