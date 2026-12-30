import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/movie_short.dart';

/// Navigation for short Home previews. Each dot announces its title and rank.
class HomeCarouselDots extends StatelessWidget {
  const HomeCarouselDots(
      {super.key,
      required this.movies,
      required this.selected,
      required this.controller});
  final List<MovieShort> movies;
  final int selected;
  final PageController controller;

  @override
  Widget build(BuildContext context) =>
      Wrap(alignment: WrapAlignment.center, children: [
        for (var i = 0; i < movies.length; i++)
          Semantics(
              button: true,
              selected: i == selected,
              label: 'Show ${movies[i].name}, ${i + 1} of ${movies.length}',
              child: InkResponse(
                  onTap: () {
                    if (MediaQuery.disableAnimationsOf(context)) {
                      controller.jumpToPage(i);
                    } else {
                      controller.animateToPage(i,
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOut);
                    }
                  },
                  child: SizedBox.square(
                      dimension: 44,
                      child: Center(
                          child: Container(
                              width: i == selected ? 22 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                  color: i == selected
                                      ? context.colors.primaryText
                                      : context.colors.light
                                          .withValues(alpha: .54),
                                  borderRadius: BorderRadius.circular(4))))))),
      ]);
}
