import 'package:flutter/material.dart';
import '../../models/flixie_pick.dart';
import 'flixie_pick_card.dart';

/// Give each poster its context before jumping to the full recommendation.
class PickMatches extends StatelessWidget {
  const PickMatches({super.key, required this.pick, required this.onMatch});
  final FlixiePick pick;
  final ValueChanged<String> onMatch;
  static const cast = 'avengers-doomsday-cast-non-superhero-movies';
  static bool supports(FlixiePick pick) =>
      pick.slug == cast || pick.slug == 'what-to-watch-after-interstellar';
  @override
  Widget build(BuildContext context) {
    final actors = pick.slug == cast;
    final theme = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(actors ? 'Pick an actor' : 'Your next recommended watch',
          style: theme.titleLarge),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (context, box) {
        final large = MediaQuery.textScalerOf(context).scale(14) > 18;
        final columns = large || box.maxWidth < 310
            ? 2
            : box.maxWidth >= 720
                ? 6
                : 3;
        final width = (box.maxWidth - 12 * (columns - 1)) / columns;
        return Wrap(spacing: 12, runSpacing: 18, children: [
          for (final film in pick.films)
            SizedBox(
                width: width,
                child: InkWell(
                  onTap: () => onMatch(film.id),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ExcludeSemantics(child: FlixiePickPoster(film: film)),
                        const SizedBox(height: 7),
                        if (film.cue.isNotEmpty)
                          Text(actors ? film.cue.split(' as ').first : film.cue,
                              style: theme.bodySmall),
                        Text(film.title, style: theme.titleSmall),
                      ]),
                ))
        ]);
      })
    ]);
  }
}
