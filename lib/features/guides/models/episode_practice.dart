import 'package:flixie_app/features/movies/models/episode_catch_up.dart';
import 'package:flixie_app/models/show.dart';

/// A fixed, spoiler-free sample. IDs are local positions, never service IDs.
/// Use the same inclusive selection and next-episode rules as show details.
class EpisodePractice {
  static const lengths = [9, 10];
  static const poster = 'assets/images/welcome/severance.jpg';
  static int id(int season, int episode) =>
      season == 1 ? episode : lengths.first + episode;

  final _ticks = <int>{};
  int season = 2;
  int get count => _ticks.length;
  bool watched(int season, int episode) => _ticks.contains(id(season, episode));

  void toggleSingle() {
    final key = id(season, 5);
    if (!_ticks.add(key)) _ticks.remove(key);
  }

  EpisodeRange through(int number) {
    final sample = TvShow(id: 0, name: 'Severance', seasons: [
      for (final (index, length) in lengths.indexed)
        TvSeason(
            id: index + 1,
            name: 'Season ${index + 1}',
            seasonNumber: index + 1,
            episodeCount: length,
            episodes: [
              for (var n = 1; n <= length; n++)
                TvEpisode(
                    id: id(index + 1, n),
                    seasonNumber: index + 1,
                    episodeNumber: n,
                    name: '',
                    airDate: '2025-01-01',
                    watched: watched(index + 1, n)),
            ])
    ]);
    return EpisodeCatchUp(sample, now: DateTime.utc(2026))
        .through(id(season, number))!;
  }

  void apply(EpisodeRange range) =>
      _ticks.addAll(range.changes.map((episode) => episode.id));

  void undo(EpisodeRange range) =>
      _ticks.removeAll(range.changes.map((episode) => episode.id));
}
