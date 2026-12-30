import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'search_content.dart';
import 'search_artwork.dart';
import 'search_save_button.dart';

class SearchMediaTile extends StatelessWidget {
  const SearchMediaTile.movie(
      {super.key,
      required MovieShort movie,
      required this.query,
      this.onTap,
      this.credits})
      : title = movie;

  factory SearchMediaTile.show(
          {required TvShow show, required String query, VoidCallback? onTap}) =>
      SearchMediaTile.movie(
          movie: MovieShort(
              id: show.id,
              name: show.name,
              poster: show.posterPath,
              mediaType: 'tv',
              releaseDate: show.firstAirDate,
              overview: show.overview,
              voteAverage: show.voteAverage),
          query: query,
          onTap: onTap);

  final MovieShort title;
  final String query;
  final VoidCallback? onTap;
  final Widget? credits;

  @override
  Widget build(BuildContext context) {
    final year = searchReleaseYear(title.releaseDate);
    final rating = title.voteAverage;
    final showRating = rating != null &&
        rating > 0 &&
        !hideMovieRatings(context, title.id, isShow: title.isShow);
    final description = title.overview?.trim() ?? '';
    final copy =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SearchHighlightedText(
          text: title.name,
          query: query,
          baseStyle: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -.35,
              height: 1.32,
              color: context.colors.white)),
      const SizedBox(height: 5),
      Wrap(
          spacing: 10,
          runSpacing: 3,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
                [title.isShow ? 'TV show' : 'Film', if (year != null) year]
                    .join(' · '),
                style: TextStyle(
                    color: context.colors.light,
                    fontWeight: FontWeight.w600,
                    fontSize: 13)),
            if (showRating)
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.star_rounded,
                    color: context.colors.warning, size: 17),
                const SizedBox(width: 3),
                Text(rating.toStringAsFixed(1),
                    style: TextStyle(
                        color: context.colors.warning,
                        fontSize: 13,
                        fontWeight: FontWeight.w800)),
              ]),
          ]),
      if (credits != null) ...[
        const SizedBox(height: 7),
        credits!
      ] else if (description.isNotEmpty) ...[
        const SizedBox(height: 7),
        Text(description,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 12, color: context.colors.light, height: 1.5)),
      ],
    ]);
    return LayoutBuilder(builder: (context, box) {
      final stack = box.maxWidth < MediaQuery.textScalerOf(context).scale(240);
      final poster = SearchArtwork(
          path: title.poster,
          width: box.maxWidth < 320 ? 60 : 68,
          kind: title.isShow ? 'tv' : 'movie');
      final save = SearchSaveButton(title: title);
      if (stack) {
        return Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [InkWell(onTap: onTap, child: poster), save]),
                  const SizedBox(height: 10),
                  InkWell(onTap: onTap, child: copy),
                ]));
      }
      return Row(children: [
        Expanded(
            child: InkWell(
                onTap: onTap,
                child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    child: Row(children: [
                      poster,
                      const SizedBox(width: 14),
                      Expanded(child: copy)
                    ])))),
        const SizedBox(width: 8),
        save,
      ]);
    });
  }
}
