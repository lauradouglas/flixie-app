import 'package:flixie_app/models/show.dart';

/// A continuous prefix of known, aired regular episodes. Never skip a gap
/// and then tell the viewer that every earlier season has been covered.
class EpisodeCatchUp {
  EpisodeCatchUp(TvShow show, {DateTime? now}) {
    final today =
        (now ?? DateTime.now()).toUtc().toIso8601String().substring(0, 10);
    final regular = show.seasons.where((s) => s.seasonNumber > 0).toList()
      ..sort((a, b) => a.seasonNumber.compareTo(b.seasonNumber));
    final seen = <int>{};
    for (final season in regular) {
      final number = season.seasonNumber;
      final items = show.episodesForSeason(number).toList()
        ..sort((a, b) => a.episodeNumber.compareTo(b.episodeNumber));
      final expected = season.catalogueEpisodeCount;
      if (number != bySeason.length + 1 ||
          items.isEmpty ||
          (expected != null && expected != items.length) ||
          (season.episodeCount != null &&
              season.episodeCount != items.length)) {
        incomplete = true;
        return;
      }
      // Combined episodes can skip a broadcast number. Only allow a jump
      // when the independent catalogue count confirms the full season.
      var previous = 0;
      for (final episode in items) {
        final day = episode.airDate ?? '';
        if (episode.id <= 0 ||
            !seen.add(episode.id) ||
            episode.seasonNumber != number ||
            episode.episodeNumber <= previous ||
            ((previous == 0 || expected == null) &&
                episode.episodeNumber != previous + 1) ||
            day.length != 10 ||
            DateTime.tryParse('${day}T00:00:00Z')
                    ?.toIso8601String()
                    .substring(0, 10) !=
                day) {
          incomplete = true;
          return;
        }
        if (day.compareTo(today) > 0) return;
        previous = episode.episodeNumber;
        (bySeason[number] ??= []).add(episode);
        _ordered.add(episode);
      }
    }
  }

  final bySeason = <int, List<TvEpisode>>{};
  final _ordered = <TvEpisode>[];
  bool incomplete = false;

  EpisodeRange? through(int id) {
    final index = _ordered.indexWhere((e) => e.id == id);
    if (index < 0) return null;
    return EpisodeRange(
        _ordered[index],
        index + 1,
        _ordered
            .take(index + 1)
            .where((e) => !e.watched)
            .toList(growable: false),
        _ordered.skip(index + 1).where((e) => !e.watched).firstOrNull);
  }
}

class EpisodeRange {
  const EpisodeRange(this.end, this.total, this.changes, this.next);
  final TvEpisode end;
  final int total;
  final List<TvEpisode> changes;
  final TvEpisode? next;
  int get alreadyWatched => total - changes.length;

  String get description {
    final season = end.seasonNumber;
    final prior = season == 1
        ? ''
        : season == 2
            ? 'Season 1 and '
            : 'Seasons 1–${season - 1} and ';
    final part = end.episodeNumber == 1
        ? 'episode 1'
        : 'episodes 1–${end.episodeNumber}';
    return season == 1 ? 'Season 1, $part' : '$prior$part of season $season';
  }
}

class EpisodeCatchUpReceipt {
  const EpisodeCatchUpReceipt(this.episodeIds, this.revision);
  final Set<int> episodeIds;
  final String revision;
  static EpisodeCatchUpReceipt parse(Object? data, Set<int> expected,
      {String? undoRevision}) {
    if (data is! Map || data['episodeIds'] is! List) {
      throw const FormatException();
    }
    final applied = (data['episodeIds'] as List).cast<int>().toSet();
    final revision = undoRevision ?? data['revision'];
    if (applied.length != (data['episodeIds'] as List).length ||
        !expected.containsAll(applied) ||
        (undoRevision == null && applied.length != expected.length) ||
        revision is! String ||
        DateTime.tryParse(revision) == null) {
      throw const FormatException();
    }
    return EpisodeCatchUpReceipt(applied, revision);
  }
}
