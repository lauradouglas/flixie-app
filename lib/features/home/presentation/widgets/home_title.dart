import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/models/home_image_urls.dart';
import 'package:flixie_app/models/movie_short.dart';

class HomePoster extends StatelessWidget {
  const HomePoster(this.movie, {super.key});
  final MovieShort movie;

  @override
  Widget build(BuildContext context) {
    final url = homeRecommendationImageUrl(movie.poster);
    final fallback =
        Center(child: Icon(Icons.movie_outlined, color: context.colors.light));
    return AspectRatio(
        aspectRatio: 2 / 3,
        child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: ColoredBox(
                color: context.colors.surfaceElevated,
                child: url == null
                    ? fallback
                    : CachedNetworkImage(
                        imageUrl: url,
                        fit: BoxFit.contain,
                        errorWidget: (_, __, ___) => fallback))));
  }
}

class HomeTitleMetadata extends StatelessWidget {
  const HomeTitleMetadata(this.movie, {super.key});
  final MovieShort movie;
  @override
  Widget build(BuildContext context) {
    // Cinema supplies ISO dates while Trending can send "Fri May 25 1979".
    final year = RegExp(r'\b(?:18|19|20)\d{2}\b')
        .firstMatch(movie.releaseDate ?? '')
        ?.group(0);
    return Text(
        [
          if (year != null) year,
          if (movie.isShow) 'TV show',
          if (movie.genres.isNotEmpty)
            movie.genres.first
          else if (!movie.isShow)
            'Film'
        ].join('  ·  '),
        style: TextStyle(
            color: context.colors.light,
            fontSize: 13,
            height: 1.4,
            fontWeight: FontWeight.w600));
  }
}

class HomeSaveButton extends StatelessWidget {
  const HomeSaveButton({super.key, required this.saved, required this.onSave});
  final bool saved;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
      onPressed: onSave,
      style: FilledButton.styleFrom(
          textStyle: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(fontSize: 14, fontWeight: FontWeight.w700),
          foregroundColor: Colors.white,
          backgroundColor:
              saved ? FlixieColors.primaryShade : const Color(0xFF7041EE),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10)),
      label: Text(saved ? 'Saved' : 'Watchlist'),
      icon: Icon(
          saved ? Icons.bookmark_added_outlined : Icons.bookmark_add_outlined,
          size: 20));
}

/// The catalogue score is distinct from ratings shared by friends.
class CinemaRating extends StatelessWidget {
  const CinemaRating(this.movie, {super.key});
  final MovieShort movie;

  @override
  Widget build(BuildContext context) {
    if (hideMovieRatings(context, movie.id)) return const SizedBox.shrink();
    final value = movie.voteAverage;
    if (value == null || !value.isFinite || value <= 0 || value > 10) {
      return const SizedBox.shrink();
    }
    final number = value.toStringAsFixed(1);
    return Semantics(
        label: 'TMDB rating $number out of 10',
        excludeSemantics: true,
        child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.star_rounded,
                  size: 15,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xffffb866)
                      : const Color(0xff965300)),
              const SizedBox(width: 3),
              Flexible(
                  child: Text('$number/10',
                      style: TextStyle(
                          fontSize: 12,
                          color: context.colors.light,
                          fontWeight: FontWeight.w700))),
            ])));
  }
}
