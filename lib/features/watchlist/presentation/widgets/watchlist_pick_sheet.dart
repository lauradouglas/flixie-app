import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../models/watchlist_show_entry.dart';
import '../controllers/watchlist_controller.dart';
import '../watchlist_selection.dart';
import 'watchlist_artwork.dart';
import 'watchlist_providers_inline.dart';

Future<Object?> pickFromWatchlist(
    BuildContext context, WatchlistController library) async {
  final owner = library.user?.id;
  if (owner == null) return null;
  return showFlixiePromptSheet<Object>(
      context: context,
      maxWidth: 520,
      maxHeightFraction: .88,
      builder: (_) => AccountPromptGuard(owner: owner, child: _Pick(library)));
}

class _Pick extends StatefulWidget {
  const _Pick(this.library);
  final WatchlistController library;
  @override
  State<_Pick> createState() => _PickState();
}

class _PickState extends State<_Pick> {
  final _random = Random();
  String? _previous;
  Object _choose(List<Object> choices) {
    final library = widget.library;
    final others =
        choices.where((e) => library.experienceKey(e) != _previous).toList();
    final chosen = others.isEmpty
        ? choices.first
        : library.usesExperience
            ? others.first
            : others[_random.nextInt(others.length)];
    _previous = library.experienceKey(chosen);
    return chosen;
  }

  @override
  Widget build(BuildContext context) {
    final library = widget.library;
    return ListenableBuilder(
        listenable: library,
        builder: (context, _) {
          final pool = library.visibleItems.where(canPickTonight).toList();
          if (pool.isEmpty) {
            return const Text('No released titles match these filters.');
          }
          final item = pool
                  .where((e) => library.experienceKey(e) == _previous)
                  .firstOrNull ??
              _choose(pool);
          library.scheduleEnrichment([item], friends: false);
          final movie = item is WatchlistMovie ? item.movie : null;
          final show = item is WatchlistShowEntry ? item : null;
          final id = movie?.id ?? show!.showId;
          final title = movie?.title ?? show!.title;
          final minutes = movie?.runtime ?? show?.runtime;
          final providers = show == null
              ? library.movieWatchProviders[id]
              : library.showWatchProviders[id];
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Expanded(
                      child: Text('Tonight’s pick',
                          style: Theme.of(context).textTheme.titleLarge)),
                  IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close)),
                ]),
                const SizedBox(height: 12),
                Center(
                    child: WatchlistArtwork(
                        width: 152,
                        path: movie?.posterPath ?? show?.posterPath)),
                const SizedBox(height: 16),
                Text(title,
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center),
                const SizedBox(height: 6),
                WatchlistMetadata(
                    center: true,
                    id: id,
                    show: show != null,
                    rating: movie?.voteAverage ?? show?.voteAverage,
                    label: [
                      (movie?.releaseDate ?? show?.firstAirDate)!
                          .split('-')
                          .first,
                      if (show != null)
                        'TV show'
                      else if (movie!.genres.isNotEmpty)
                        movie.genres.first,
                      if (minutes != null && minutes > 0)
                        '${watchTime(minutes)}${show != null ? ' / ep' : ''}'
                    ].join(' · ')),
                if (library.usesExperience)
                  Text(
                      library.experienceFits[library.experienceKey(item)]
                              ?.reasons
                              .join(' · ') ??
                          '',
                      textAlign: TextAlign.center),
                if (providers != null)
                  Center(
                      child: WatchlistProvidersInline(
                          summary: true,
                          providers: providers,
                          userWatchProviderIds: library.userWatchProviderIds,
                          userWatchProviderMatchKeys:
                              library.userWatchProviderMatchKeys,
                          isLoading: false,
                          region: library.user?.watchProviderRegion ?? 'GB')),
                const SizedBox(height: 12),
                FilledButton(
                    onPressed: () => Navigator.pop(context, item),
                    child: const Text('Title details')),
                if (pool.length > 1) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                      onPressed: () => setState(() => _choose(pool)),
                      icon: const Icon(Icons.shuffle),
                      label: const Text('Pick again')),
                ]
              ]);
        });
  }
}
