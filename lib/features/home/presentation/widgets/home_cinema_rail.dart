import 'package:flutter/material.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'home_title.dart';

class HomeCinemaRail extends StatelessWidget {
  const HomeCinemaRail(
      {super.key, required this.movies, required this.onDetails});
  final List<MovieShort> movies;
  final ValueChanged<MovieShort> onDetails;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final width = box.maxWidth;
        final cardWidth = width >= 510
            ? (width - 36) / 4
            : width * (width < 330 ? .34 : .278);
        final scaledWidth =
            MediaQuery.textScalerOf(context).scale(92).clamp(cardWidth, width);
        return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final (index, movie) in movies.take(4).indexed) ...[
                if (index > 0) const SizedBox(width: 12),
                SizedBox(
                    width: scaledWidth,
                    child: Semantics(
                        button: true,
                        child: InkWell(
                            onTap: () => onDetails(movie),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  HomePoster(movie),
                                  const SizedBox(height: 9),
                                  Text(movie.name,
                                      style: const TextStyle(
                                          fontSize: 14,
                                          height: 1.34,
                                          letterSpacing: -.22,
                                          fontWeight: FontWeight.w700)),
                                  CinemaRating(movie),
                                ])))),
              ]
            ]));
      });
}
