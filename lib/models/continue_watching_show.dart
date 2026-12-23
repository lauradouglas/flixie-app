class ContinueWatchingShow {
  const ContinueWatchingShow({
    required this.showId,
    required this.name,
    required this.watchedEpisodes,
    required this.totalEpisodes,
    required this.completionPercent,
    this.posterPath,
    this.backdropPath,
    this.lastWatchedEpisode,
    this.quickProgress,
    this.isCached = false,
  });

  final int showId;
  final String name;
  final String? posterPath;
  final String? backdropPath;
  final int watchedEpisodes;
  final int totalEpisodes;
  final int completionPercent;
  final ContinueWatchingEpisode? lastWatchedEpisode;
  final ContinueWatchingQuickProgress? quickProgress;
  final bool isCached;

  ContinueWatchingShow asCached() => ContinueWatchingShow(
      showId: showId,
      name: name,
      watchedEpisodes: watchedEpisodes,
      totalEpisodes: totalEpisodes,
      completionPercent: completionPercent,
      posterPath: posterPath,
      backdropPath: backdropPath,
      lastWatchedEpisode: lastWatchedEpisode,
      quickProgress: quickProgress,
      isCached: true);

  Map<String, dynamic> toJson() => {
        'showId': showId,
        'name': name,
        'posterPath': posterPath,
        'backdropPath': backdropPath,
        'watchedEpisodes': watchedEpisodes,
        'totalEpisodes': totalEpisodes,
        'completionPercent': completionPercent,
        if (lastWatchedEpisode != null)
          'lastWatchedEpisode': {
            'seasonNumber': lastWatchedEpisode!.seasonNumber,
            'episodeNumber': lastWatchedEpisode!.episodeNumber,
            // Episode titles are unnecessary in a saved Home presentation copy.
          },
        if (quickProgress != null) 'quickProgress': quickProgress!.toJson(),
      };

  factory ContinueWatchingShow.fromJson(Map<String, dynamic> json) {
    final episode = json['lastWatchedEpisode'];
    return ContinueWatchingShow(
      showId: (json['showId'] as num).toInt(),
      name: json['name'] as String? ?? 'Unknown Show',
      posterPath: json['posterPath'] as String?,
      backdropPath: json['backdropPath'] as String?,
      watchedEpisodes: (json['watchedEpisodes'] as num?)?.toInt() ?? 0,
      totalEpisodes: (json['totalEpisodes'] as num?)?.toInt() ?? 0,
      completionPercent: (json['completionPercent'] as num?)?.toInt() ?? 0,
      lastWatchedEpisode: episode is Map<String, dynamic>
          ? ContinueWatchingEpisode.fromJson(episode)
          : null,
      quickProgress:
          ContinueWatchingQuickProgress.tryParse(json['quickProgress']),
    );
  }
}

/// Sufficient for a fresh next-episode card; catch-up still needs the catalogue.
class ContinueWatchingQuickProgress {
  const ContinueWatchingQuickProgress(
      {required this.episodeId,
      required this.seasonNumber,
      required this.episodeNumber,
      required this.airDate,
      required this.seasonWatchedEpisodes,
      required this.seasonTotalEpisodes,
      required this.supportsQuickActions,
      this.supportsMarkNext = false});
  final int episodeId, seasonNumber, episodeNumber;
  final String airDate;
  final int seasonWatchedEpisodes, seasonTotalEpisodes;
  final bool supportsQuickActions, supportsMarkNext;

  bool released({DateTime? now}) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(airDate)) return false;
    final parsed = DateTime.tryParse(airDate);
    if (parsed == null ||
        parsed.toIso8601String().substring(0, 10) != airDate) {
      return false;
    }
    final today = now ?? DateTime.now();
    return !DateTime(parsed.year, parsed.month, parsed.day)
        .isAfter(DateTime(today.year, today.month, today.day));
  }

  Map<String, dynamic> toJson() => {
        'nextEpisode': {
          'id': episodeId,
          'seasonNumber': seasonNumber,
          'episodeNumber': episodeNumber,
          'airDate': airDate
        },
        'seasonWatchedEpisodes': seasonWatchedEpisodes,
        'seasonTotalEpisodes': seasonTotalEpisodes,
        'capabilities': {
          'undated': supportsQuickActions,
          'conditionalUndo': supportsQuickActions,
          if (supportsMarkNext) 'markNext': true,
        },
      };

  static ContinueWatchingQuickProgress? tryParse(Object? value) {
    if (value is! Map) return null;
    final episode = value['nextEpisode'], caps = value['capabilities'];
    if (episode is! Map || caps is! Map) return null;
    final id = episode['id'],
        season = episode['seasonNumber'],
        number = episode['episodeNumber'];
    final watched = value['seasonWatchedEpisodes'],
        total = value['seasonTotalEpisodes'];
    final date = episode['airDate'];
    if (id is! int ||
        id <= 0 ||
        season is! int ||
        season <= 0 ||
        number is! int ||
        number <= 0 ||
        watched is! int ||
        total is! int ||
        total <= 0 ||
        watched < 0 ||
        watched >= total ||
        date is! String) {
      return null;
    }
    final result = ContinueWatchingQuickProgress(
        episodeId: id,
        seasonNumber: season,
        episodeNumber: number,
        airDate: date,
        seasonWatchedEpisodes: watched,
        seasonTotalEpisodes: total,
        supportsMarkNext: caps['markNext'] == true,
        supportsQuickActions:
            caps['undated'] == true && caps['conditionalUndo'] == true);
    return result.released() ? result : null;
  }
}

class ContinueWatchingEpisode {
  const ContinueWatchingEpisode({
    required this.seasonNumber,
    required this.episodeNumber,
    this.title,
  });

  final int seasonNumber;
  final int episodeNumber;
  final String? title;

  factory ContinueWatchingEpisode.fromJson(Map<String, dynamic> json) {
    return ContinueWatchingEpisode(
      seasonNumber: (json['seasonNumber'] as num?)?.toInt() ?? 0,
      episodeNumber: (json['episodeNumber'] as num?)?.toInt() ?? 0,
      title: json['title'] as String?,
    );
  }
}
