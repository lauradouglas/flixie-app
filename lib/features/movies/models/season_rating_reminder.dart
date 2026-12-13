import 'package:flixie_app/models/show.dart';

/// A local invitation, never a replacement for current server progress/rating.
class SeasonRatingReminder {
  const SeasonRatingReminder({
    required this.showId,
    required this.showTitle,
    required this.seasonNumber,
    required this.episodeIds,
    required this.completedAt,
    this.posterPath,
  });
  final int showId, seasonNumber;
  final String showTitle;
  final String? posterPath;
  final List<int> episodeIds;
  final DateTime completedAt;
  String get key => '$showId:$seasonNumber';
  Map<String, dynamic> toJson() => {
        'showId': showId,
        'showTitle': showTitle,
        'seasonNumber': seasonNumber,
        'posterPath': posterPath,
        'episodeIds': episodeIds,
        'completedAt': completedAt.toUtc().toIso8601String(),
      };
  factory SeasonRatingReminder.fromJson(Map<String, dynamic> json) =>
      SeasonRatingReminder(
          showId: json['showId'] as int,
          showTitle: json['showTitle'] as String,
          seasonNumber: json['seasonNumber'] as int,
          posterPath: json['posterPath'] as String?,
          episodeIds: List<int>.from(json['episodeIds'] as List),
          completedAt: DateTime.parse(json['completedAt'] as String));
}

/// Requires the declared full regular season, including known release dates.
/// A partial catalogue or the latest available episode is insufficient.
bool isSeasonComplete(TvShow show, int number, {DateTime? now}) {
  if (number <= 0) return false;
  final season =
      show.seasons.where((s) => s.seasonNumber == number).firstOrNull;
  final count = season?.episodeCount;
  if (season == null ||
      !season.episodeCountConfirmed ||
      count == null ||
      count <= 0 ||
      count > 500) {
    return false;
  }
  final episodes = show.episodesForSeason(number);
  if (episodes.length != count ||
      episodes.map((e) => e.id).toSet().length != count) {
    return false;
  }
  final today = now ?? DateTime.now();
  return episodes.every((e) {
        final date = DateTime.tryParse(e.airDate ?? '');
        return e.id > 0 &&
            e.seasonNumber == number &&
            e.episodeNumber > 0 &&
            e.watched &&
            date != null &&
            !DateTime(date.year, date.month, date.day)
                .isAfter(DateTime(today.year, today.month, today.day));
      }) &&
      episodes
          .map((e) => e.episodeNumber)
          .toSet()
          .containsAll(List.generate(count, (i) => i + 1));
}

SeasonRatingReminder? newlyCompletedSeason(TvShow before, TvShow after,
    {DateTime? now}) {
  if (before.id != after.id || after.name.trim().isEmpty) return null;
  final complete = after.seasons
      .where((s) =>
          isSeasonComplete(after, s.seasonNumber, now: now) &&
          !isSeasonComplete(before, s.seasonNumber, now: now))
      .toList()
    ..sort((a, b) => b.seasonNumber.compareTo(a.seasonNumber));
  if (complete.isEmpty) return null;
  final season = complete.first;
  return SeasonRatingReminder(
      showId: after.id,
      showTitle: after.name,
      seasonNumber: season.seasonNumber,
      posterPath: season.posterPath ?? after.posterPath,
      episodeIds: after
          .episodesForSeason(season.seasonNumber)
          .map((e) => e.id)
          .toList(),
      completedAt: now ?? DateTime.now());
}
