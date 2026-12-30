import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/storage/library_image_warmup.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'watchlist_poster_placeholder.dart';

class WatchlistArtwork extends StatelessWidget {
  const WatchlistArtwork(
      {super.key, required this.path, required this.width, this.fallbackTitle});
  final String? path;
  final String? fallbackTitle;
  final double width;
  @override
  Widget build(BuildContext context) {
    final source = path;
    Widget placeholder() => Stack(fit: StackFit.expand, children: [
          const WatchlistPosterPlaceholder(),
          if (fallbackTitle case final title?)
            Container(
                color: context.colors.surfaceElevated,
                alignment: Alignment.center,
                padding: const EdgeInsets.all(5),
                child: SingleChildScrollView(
                    child: Text(title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.bold))))
        ]);
    return SizedBox(
        width: width,
        height: width * 1.5,
        child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: source == null || source.isEmpty
                ? placeholder()
                : CachedNetworkImage(
                    imageUrl: source.startsWith('http')
                        ? source
                        : 'https://image.tmdb.org/t/p/w342$source',
                    fit: BoxFit.contain,
                    memCacheWidth: width <= 70
                        ? watchlistPosterDecodeWidth(
                            MediaQuery.devicePixelRatioOf(context))
                        : null,
                    placeholder: (_, __) => const WatchlistPosterPlaceholder(),
                    errorWidget: (_, __, ___) => placeholder())));
  }
}

String watchTime(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return [if (hours > 0) '${hours}h', if (rest > 0) '${rest}m'].join(' ');
}

class WatchlistMetadata extends StatelessWidget {
  const WatchlistMetadata(
      {super.key,
      required this.id,
      required this.show,
      required this.label,
      this.rating,
      this.center = false});
  final int id;
  final bool show, center;
  final String label;
  final double? rating;
  @override
  Widget build(BuildContext context) {
    final hidden = hideMovieRatings(context, id, isShow: show);
    final score = rating;
    return Wrap(
        spacing: 8,
        runSpacing: 3,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: center ? WrapAlignment.center : WrapAlignment.start,
        children: [
          if (label.isNotEmpty)
            Text(label,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: context.colors.light)),
          if (!hidden && score != null && score > 0 && score <= 10)
            Semantics(
                label: 'TMDB rating ${score.toStringAsFixed(1)} out of 10',
                excludeSemantics: true,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.star_rounded,
                      size: 16, color: context.colors.tertiary),
                  const SizedBox(width: 2),
                  Text(score.toStringAsFixed(1),
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: context.colors.tertiary))
                ]))
        ]);
  }
}
