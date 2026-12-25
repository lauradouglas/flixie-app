import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

import '../../models/walkthrough.dart';

/// Local artwork and fictional example offers. Never query the viewer’s library.
enum SampleFilm {
  alien('Alien', 'assets/images/why-flixie-alien.jpg'),
  arrival('Arrival', 'assets/editorial/posters/arrival.jpg'),
  getOut('Get Out', 'assets/editorial/posters/get-out.jpg');

  const SampleFilm(this.title, this.asset);
  final String title, asset;

  Widget poster(double width) => ClipRRect(
      borderRadius: BorderRadius.circular(7),
      child: Image.asset(asset,
          width: width,
          height: width * 1.5,
          fit: BoxFit.contain,
          excludeFromSemantics: true));
}

class FilmPreview extends StatelessWidget {
  const FilmPreview({super.key, required this.guide});
  final Walkthrough guide;

  @override
  Widget build(BuildContext context) {
    final (icon, detail) = switch (guide) {
      Walkthrough.rateAndLog => (Icons.star_rounded, '9/10 · Watched today'),
      Walkthrough.rewatch => (
          Icons.history_rounded,
          'Watched twice · 7/10 → 9/10'
        ),
      Walkthrough.services => (
          Icons.live_tv_rounded,
          'Included with a sample subscription'
        ),
      Walkthrough.addFavourite => (
          Icons.favorite_rounded,
          'Added to favourite films'
        ),
      Walkthrough.rankFavourites => (
          Icons.format_list_numbered_rounded,
          'From third place to first'
        ),
      Walkthrough.episodeCatchUp => throw StateError('Use the episode preview'),
    };
    return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: ExampleFilmCard(
            film: guide == Walkthrough.services
                ? SampleFilm.arrival
                : SampleFilm.alien,
            detail: detail,
            icon: icon));
  }
}

class ExampleFilmCard extends StatelessWidget {
  const ExampleFilmCard(
      {super.key,
      this.film = SampleFilm.alien,
      required this.detail,
      this.icon,
      this.child});
  final SampleFilm film;
  final String detail;
  final IconData? icon;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
          color: context.colors.surfaceElevated,
          borderRadius: BorderRadius.circular(16)),
      child: Padding(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              film.poster(60),
              const SizedBox(width: 14),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(film.title, style: theme.titleMedium),
                    const SizedBox(height: 6),
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (icon != null) ...[
                            Icon(icon,
                                size: 20, color: context.colors.primaryText),
                            const SizedBox(width: 6)
                          ],
                          Expanded(
                              child: Text(detail,
                                  style: theme.bodyMedium
                                      ?.copyWith(color: context.colors.light))),
                        ]),
                  ])),
            ]),
            if (child != null) ...[const SizedBox(height: 14), child!],
          ])),
    );
  }
}

class ExampleShelf extends StatelessWidget {
  const ExampleShelf(this.order, {super.key, this.ranked = true});
  final List<SampleFilm> order;
  final bool ranked;

  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final (index, film) in order.indexed) ...[
        if (index > 0) const SizedBox(width: 12),
        Expanded(
            child: Column(children: [
          AspectRatio(aspectRatio: 2 / 3, child: film.poster(double.infinity)),
          const SizedBox(height: 6),
          Text(ranked ? '${index + 1}. ${film.title}' : film.title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium),
        ])),
      ],
    ]);
  }
}
