import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/tmdb_thumbnail.dart';
import '../../models/flixie_pick.dart';

class FlixiePickPosters extends StatelessWidget {
  const FlixiePickPosters(
      {super.key, required this.films, this.columns = 4, this.onFilmSelected});
  final List<FlixiePickFilm> films;
  final int columns;
  final ValueChanged<FlixiePickFilm>? onFilmSelected;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final width = (box.maxWidth - 10 * (columns - 1)) / columns;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (final film in films)
            SizedBox(
                width: width,
                child: onFilmSelected == null
                    ? FlixiePickPoster(film: film)
                    : Semantics(
                        button: true,
                        label: 'View ${film.title}',
                        child: InkWell(
                            onTap: () => onFilmSelected!(film),
                            child: FlixiePickPoster(film: film)))),
        ]);
      });
}

class FlixiePickPoster extends StatelessWidget {
  const FlixiePickPoster({super.key, required this.film});
  final FlixiePickFilm film;

  @override
  Widget build(BuildContext context) => ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: AspectRatio(
          aspectRatio: 2 / 3,
          child: film.hasBundledPoster
              ? Image.asset(film.posterAsset,
                  semanticLabel: '${film.title} poster', fit: BoxFit.contain)
              : switch (film.remotePoster) {
                  final image? => Semantics(
                      image: true,
                      label: '${film.title} poster',
                      child: TmdbThumbnail(
                          image: image,
                          errorWidget: (_, __, ___) =>
                              const Icon(Icons.image_not_supported_outlined))),
                  null => const Icon(Icons.image_not_supported_outlined),
                }));
}

class FlixiePickMetadata extends StatelessWidget {
  const FlixiePickMetadata({super.key, required this.pick});
  final FlixiePick pick;
  @override
  Widget build(BuildContext context) => DefaultTextStyle(
      style: Theme.of(context)
          .textTheme
          .labelMedium!
          .copyWith(color: context.colors.light),
      child: Wrap(spacing: 16, runSpacing: 6, children: [
        if (pick.titleCount > 0)
          Text(
              '${pick.titleCount} ${pick.containsShows ? (pick.titleCount == 1 ? "title" : "titles") : (pick.titleCount == 1 ? "film" : "films")}'),
        Text('${pick.readMinutes} min read'),
        if (pick.spoilerFree) const Text('Spoiler-free'),
      ]));
}

class FlixiePickCard extends StatelessWidget {
  const FlixiePickCard({super.key, required this.pick});
  final FlixiePick pick;

  @override
  Widget build(BuildContext context) => Material(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (pick.coverFilms.isNotEmpty)
          ColoredBox(
              color: context.colors.surfaceElevated,
              child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FlixiePickPosters(films: pick.coverFilms))),
        Padding(
            padding: const EdgeInsets.all(20),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(pick.title,
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 14),
              Text(pick.deck, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 18),
              FlixiePickMetadata(pick: pick),
              const SizedBox(height: 18),
              FilledButton.icon(
                  onPressed: () => context.push(pick.path),
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const Text('Read the picks')),
            ])),
      ]));
}
