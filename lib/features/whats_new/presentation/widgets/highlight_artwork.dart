import 'package:flixie_app/features/guides/models/episode_practice.dart';
import 'package:flixie_app/features/guides/presentation/widgets/film_examples.dart';
import 'package:flutter/material.dart';

import '../../models/app_update.dart';

/// These are local illustrations of the actions described below the carousel.
/// No live activity, member details or network images are read.
class HighlightArtwork extends StatelessWidget {
  const HighlightArtwork({super.key, required this.feature});
  final UpdateHighlight feature;

  @override
  Widget build(BuildContext context) {
    final (poster, accent) = switch (feature) {
      UpdateHighlight.catchUp => (
          EpisodePractice.poster,
          const Color(0xff57edca)
        ),
      UpdateHighlight.log => (SampleFilm.alien.asset, const Color(0xffffd371)),
      UpdateHighlight.home => (
          SampleFilm.arrival.asset,
          const Color(0xffbdabff)
        ),
      UpdateHighlight.friends => (
          SampleFilm.getOut.asset,
          const Color(0xffffbc5d)
        ),
      UpdateHighlight.plans => (
          'assets/images/welcome/grand-budapest-hotel.jpg',
          const Color(0xffff869d)
        ),
      UpdateHighlight.speed => (
          'assets/images/welcome/the-bear.jpg',
          const Color(0xff82d7ff)
        ),
    };
    return ExcludeSemantics(
        child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: RadialGradient(
                  center: const Alignment(-.65, .22),
                  radius: 1.25,
                  colors: [
                    Color.alphaBlend(
                        accent.withValues(alpha: .38), const Color(0xff1a1430)),
                    const Color(0xff151229)
                  ]),
              border: Border.all(color: accent.withValues(alpha: .24)),
            ),
            child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: FittedBox(
                    fit: BoxFit.contain,
                    child: SizedBox(
                        width: 286,
                        height: 132,
                        child: feature == UpdateHighlight.home
                            ? Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                    for (final film in SampleFilm.values)
                                      film.poster(
                                          film == SampleFilm.arrival ? 86 : 68),
                                  ])
                            : Row(children: [
                                ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.asset(poster,
                                        width: 88,
                                        height: 132,
                                        fit: BoxFit.contain)),
                                const SizedBox(width: 18),
                                Expanded(
                                    child: MediaQuery.withNoTextScaling(
                                        child: _example(accent))),
                              ]))))));
  }

  Widget _example(Color accent) {
    Widget caption(String text, {double size = 15}) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: size,
                fontWeight: FontWeight.w800,
                color: Colors.white)));
    Widget action(IconData icon, String text) =>
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: accent, size: 22),
          const SizedBox(width: 7),
          Flexible(child: caption(text)),
        ]);
    return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: switch (feature) {
          UpdateHighlight.catchUp => [
              caption('Severance · S2 E5'),
              const SizedBox(height: 12),
              Wrap(spacing: 4, runSpacing: 5, children: [
                for (var i = 0; i < 14; i++)
                  Icon(Icons.check_circle_rounded, color: accent, size: 20)
              ]),
              const SizedBox(height: 8),
              caption('14 watched'),
            ],
          UpdateHighlight.log => [
              action(Icons.star_rounded, 'Rate & log'),
              const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                  child: Divider(color: Colors.white24, height: 1)),
              action(Icons.replay_rounded, 'Log again'),
            ],
          UpdateHighlight.home => const <Widget>[],
          UpdateHighlight.friends => [
              caption('10 / 10', size: 29),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (int i = 0; i < 5; i++)
                  Icon(Icons.star_rounded, color: accent, size: 22)
              ]),
              const SizedBox(height: 10),
              caption('3 friends'),
            ],
          UpdateHighlight.plans => [
              const Icon(Icons.play_circle_fill_rounded,
                  color: Color(0xffff5563), size: 54),
              const SizedBox(height: 4),
              caption('Watch trailer'),
            ],
          UpdateHighlight.speed => [
              Icon(Icons.fast_forward_rounded, color: accent, size: 54),
              caption('Next episode'),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                  value: .82,
                  color: accent,
                  backgroundColor: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                  minHeight: 6),
            ],
        });
  }
}
