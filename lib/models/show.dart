import 'package:flixie_app/models/show_episode_progress.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/profile_avatar.dart';

class TvShow {
  final int id;
  final String name;
  final String? firstAirDate;
  final String? lastAirDate;
  final String? overview;
  final String? posterPath;
  final String? backdropPath;
  final double? popularity;
  final double? voteAverage;
  final double? tmdbRating;
  final double? imdbRating;
  final String? imdbRatingLabel;
  final String? rottenTomatoRatingLabel;
  final String? metascoreRatingLabel;
  final double? flixieScore;
  final int? flixieRatingCount;
  final int? tmdbVoteCount;
  final double? friendRating;
  final int? friendRecommendPercent;
  final int? voteCount;
  final int? numberOfSeasons;
  final int? numberOfEpisodes;
  final String? tagline;
  final String? status;
  final String? originalLanguage;
  final List<String> originCountry;
  final List<String> genres;
  final List<String> networks;
  final List<String> createdBy;
  final List<TvSeason> seasons;
  final List<TvEpisode> episodes;
  final List<TvShowCredit> cast;
  final List<TvShowCredit> crew;
  final List<TvShow> similarShows;
  final List<TvShowFriendActivity> friendActivity;
  final TvShowFriendSummary? friendSummary;
  final List<WatchProvider> watchProviders;
  final int? watchedEpisodeCount;

  /// Private season-index snapshot. Absent for guests and older servers.
  final bool? episodeReminderEnabled;
  final bool supportsEpisodeBatch;
  final bool supportsEpisodeCatchUp;
  final bool episodeMetadataUnavailable;
  final int? episodeRuntime;

  const TvShow({
    required this.id,
    required this.name,
    this.firstAirDate,
    this.lastAirDate,
    this.overview,
    this.posterPath,
    this.backdropPath,
    this.popularity,
    this.voteAverage,
    this.tmdbRating,
    this.imdbRating,
    this.imdbRatingLabel,
    this.rottenTomatoRatingLabel,
    this.metascoreRatingLabel,
    this.flixieScore,
    this.flixieRatingCount,
    this.tmdbVoteCount,
    this.friendRating,
    this.friendRecommendPercent,
    this.voteCount,
    this.numberOfSeasons,
    this.numberOfEpisodes,
    this.tagline,
    this.status,
    this.originalLanguage,
    this.originCountry = const [],
    this.genres = const [],
    this.networks = const [],
    this.createdBy = const [],
    this.seasons = const [],
    this.episodes = const [],
    this.cast = const [],
    this.crew = const [],
    this.similarShows = const [],
    this.friendActivity = const [],
    this.friendSummary,
    this.watchProviders = const [],
    this.watchedEpisodeCount,
    this.episodeReminderEnabled,
    this.supportsEpisodeBatch = false,
    this.supportsEpisodeCatchUp = false,
    this.episodeMetadataUnavailable = false,
    this.episodeRuntime,
  });

  TvShow withEpisodeProgress(Map<int, TvEpisode> changes,
      {TvSeason? loadedSeason}) {
    final updatedSeasons = [
      for (final season in seasons)
        if (season.seasonNumber == loadedSeason?.seasonNumber)
          loadedSeason!
        else if (season.episodes
            .any((episode) => changes.containsKey(episode.id)))
          season.withEpisodes(
              season.episodes.map((e) => changes[e.id] ?? e).toList())
        else
          season
    ];
    TvEpisode update(TvEpisode episode) => changes[episode.id] ?? episode;
    return TvShow(
        id: id,
        name: name,
        supportsEpisodeBatch: supportsEpisodeBatch,
        episodeReminderEnabled: episodeReminderEnabled,
        supportsEpisodeCatchUp: supportsEpisodeCatchUp,
        episodeMetadataUnavailable: episodeMetadataUnavailable,
        firstAirDate: firstAirDate,
        lastAirDate: lastAirDate,
        overview: overview,
        posterPath: posterPath,
        backdropPath: backdropPath,
        popularity: popularity,
        voteAverage: voteAverage,
        tmdbRating: tmdbRating,
        imdbRating: imdbRating,
        imdbRatingLabel: imdbRatingLabel,
        rottenTomatoRatingLabel: rottenTomatoRatingLabel,
        metascoreRatingLabel: metascoreRatingLabel,
        flixieScore: flixieScore,
        flixieRatingCount: flixieRatingCount,
        tmdbVoteCount: tmdbVoteCount,
        friendRating: friendRating,
        friendRecommendPercent: friendRecommendPercent,
        voteCount: voteCount,
        numberOfSeasons: numberOfSeasons,
        numberOfEpisodes: numberOfEpisodes,
        tagline: tagline,
        status: status,
        originalLanguage: originalLanguage,
        originCountry: originCountry,
        episodeRuntime: episodeRuntime,
        genres: genres,
        networks: networks,
        createdBy: createdBy,
        seasons: updatedSeasons,
        episodes: episodes.map(update).toList(),
        cast: cast,
        crew: crew,
        similarShows: similarShows,
        friendActivity: friendActivity,
        friendSummary: friendSummary,
        watchProviders: watchProviders,
        watchedEpisodeCount: updatedSeasons.any((s) => s.episodesPending)
            ? updatedSeasons.fold<int>(0, (n, s) => n + s.watchedEpisodeCount)
            : null);
  }

  factory TvShow.fromJson(Map<String, dynamic> json) {
    final progressByEpisodeId = _episodeProgressByEpisodeId(
      json['progress'] ??
          json['episodeProgress'] ??
          json['watchedEpisodes'] ??
          json['userState']?['watchProgress']?['progress'],
    );
    final seasons = _mapList(
      json['seasons'],
      (seasonJson) => TvSeason.fromJson(
        seasonJson,
        progressByEpisodeId: progressByEpisodeId,
      ),
    );
    final episodes = _mapList(
      json['episodes'],
      (episodeJson) => TvEpisode.fromJson(
        episodeJson,
        progress: progressByEpisodeId[_intValue(episodeJson['id'])],
      ),
    );

    return TvShow(
      id: _intValue(json['id']) ?? 0,
      episodeReminderEnabled: switch (json['userState']) {
        {'episodeReminderEnabled': final bool enabled} => enabled,
        _ => null,
      },
      supportsEpisodeBatch: json['episodeProgressCapabilities'] is Map &&
          json['episodeProgressCapabilities']['exactBatch'] == true,
      supportsEpisodeCatchUp: json['episodeProgressCapabilities'] is Map &&
          json['episodeProgressCapabilities']['catchUp'] == true,
      episodeMetadataUnavailable: json['episodeMetadataUnavailable'] == true,
      name: _stringValue(json['name'] ?? json['title']) ?? 'Unknown Show',
      firstAirDate:
          _stringValue(json['firstAirDate'] ?? json['first_air_date']),
      lastAirDate: _stringValue(json['lastAirDate'] ?? json['last_air_date']),
      overview: _stringValue(json['overview']),
      posterPath: _stringValue(
          json['posterPath'] ?? json['poster_path'] ?? json['poster']),
      backdropPath: _stringValue(json['backdropPath'] ?? json['backdrop_path']),
      popularity: _doubleValue(json['popularity']),
      voteAverage: _doubleValue(json['voteAverage'] ?? json['vote_average']),
      tmdbRating: _doubleValue(json['tmdbRating'] ?? json['tmdbVoteAverage']),
      imdbRating: _ratingValue(
        json['imdbRating'] ?? json['ratings']?['imdbRating'],
      ),
      imdbRatingLabel:
          _stringValue(json['imdbRating'] ?? json['ratings']?['imdbRating']),
      rottenTomatoRatingLabel: _stringValue(
        json['rottenTomatoRating'] ?? json['ratings']?['rottenTomatoRating'],
      ),
      metascoreRatingLabel: _stringValue(
        json['metascoreRating'] ?? json['ratings']?['metascoreRating'],
      ),
      flixieScore: _doubleValue(json['flixieScore'] ?? json['userScore']),
      flixieRatingCount: _intValue(json['flixieRatingCount']),
      tmdbVoteCount: _intValue(json['tmdbVoteCount']),
      friendRating: _doubleValue(json['friendRating'] ?? json['friendsRating']),
      friendRecommendPercent: _intValue(
        json['friendRecommendPercent'] ?? json['friendsRecommendPercent'],
      ),
      voteCount: _intValue(json['voteCount'] ?? json['vote_count']),
      numberOfSeasons: _intValue(json['numberOfSeasons'] ??
          json['number_of_seasons'] ??
          json['seasonCount']),
      numberOfEpisodes: _intValue(json['numberOfEpisodes'] ??
          json['number_of_episodes'] ??
          json['episodeCount']),
      tagline: _stringValue(json['tagline']),
      status: _stringValue(json['status']),
      originalLanguage: _stringValue(
        json['originalLanguage'] ??
            json['original_language'] ??
            json['originLanguage'],
      ),
      originCountry: _stringList(json['originCountry'] ?? json['countries']),
      episodeRuntime: _episodeRuntime(json),
      genres: _nameList(json['genres']),
      networks: _nameList(json['networks'] ?? json['network']),
      createdBy: _creatorNames(
        json['creator'] ?? json['createdBy'] ?? json['created_by'],
      ),
      seasons: seasons,
      episodes: episodes,
      cast: _mapList(
          json['cast'] ?? json['credits']?['cast'], TvShowCredit.fromJson),
      crew: _mapList(
          json['crew'] ?? json['credits']?['crew'], TvShowCredit.fromJson),
      similarShows: _mapList(
        json['similarShows'] ?? json['similar'] ?? json['recommendations'],
        TvShow.fromJson,
      ),
      friendActivity: _mapList(
        json['friendActivity'] ?? json['friendsActivity'],
        TvShowFriendActivity.fromJson,
      ),
      friendSummary: json['friendSummary'] is Map<String, dynamic>
          ? TvShowFriendSummary.fromJson(
              json['friendSummary'] as Map<String, dynamic>,
            )
          : null,
      watchProviders: _mapList(
        json['watchProviders'] ?? json['providers'],
        WatchProvider.fromJson,
      ),
      watchedEpisodeCount: _intValue(
        json['watchedEpisodeCount'] ??
            json['userState']?['watchProgress']?['watchedEpisodeCount'] ??
            json['userState']?['watchProgress']?['episodesWatched'] ??
            json['userState']?['watchProgress']?['watchedCount'],
      ),
    );
  }

  List<TvEpisode> episodesForSeason(int seasonNumber) {
    final fromFlatList =
        episodes.where((episode) => episode.seasonNumber == seasonNumber);
    if (fromFlatList.isNotEmpty) return fromFlatList.toList();
    return seasons
        .where((season) => season.seasonNumber == seasonNumber)
        .expand((season) => season.episodes)
        .toList();
  }

  bool get usesFlixScore =>
      (flixieRatingCount ?? 0) >= 20 &&
      flixieScore != null &&
      flixieScore! > 0 &&
      flixieScore! <= 10;
  double? get displayScore {
    if (usesFlixScore) return flixieScore;
    final value = tmdbRating ?? voteAverage;
    return value != null && value > 0 && value <= 10 ? value : null;
  }

  String get displayScoreSource => usesFlixScore ? 'FlixScore' : 'TMDB';

  int get resolvedEpisodeCount {
    if ((numberOfEpisodes ?? 0) > 0) return numberOfEpisodes!;
    if (episodes.isNotEmpty) return episodes.length;
    return seasons.fold<int>(0, (total, season) {
      if (season.episodes.isNotEmpty) return total + season.episodes.length;
      return total + (season.episodeCount ?? 0);
    });
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'firstAirDate': firstAirDate,
      'lastAirDate': lastAirDate,
      'overview': overview,
      'posterPath': posterPath,
      'backdropPath': backdropPath,
      'popularity': popularity,
      'voteAverage': voteAverage,
      'voteCount': voteCount,
      'tmdbRating': tmdbRating,
      'tmdbVoteCount': tmdbVoteCount,
      'flixieScore': flixieScore,
      'flixieRatingCount': flixieRatingCount,
      'episodeRuntime': episodeRuntime,
      'genres': genres,
      'numberOfSeasons': numberOfSeasons,
      'numberOfEpisodes': numberOfEpisodes,
      'tagline': tagline,
      'status': status,
    };
  }
}

class TvSeason {
  final int id;
  final int seasonNumber;
  final String name;
  final String? overview;
  final String? posterPath;
  final String? airDate;
  final int? episodeCount;

  /// Expected number of entries from the show catalogue, independent of
  /// how many episode records were returned by the season endpoint.
  final int? catalogueEpisodeCount;
  final bool episodeCountConfirmed;
  final int watchedEpisodeCount;
  final List<TvEpisode> episodes;

  // Only an explicit index row needs a fetch. Empty legacy seasons are complete.
  final Map<int, Map<String, dynamic>>? pendingProgress;
  bool get episodesPending => pendingProgress != null;

  const TvSeason({
    required this.id,
    required this.seasonNumber,
    required this.name,
    this.overview,
    this.posterPath,
    this.airDate,
    this.episodeCount,
    this.catalogueEpisodeCount,
    this.episodeCountConfirmed = true,
    this.pendingProgress,
    this.watchedEpisodeCount = 0,
    this.episodes = const [],
  });

  TvSeason resolve(Map<String, dynamic> data) {
    final detail = TvSeason.fromJson(data,
        progressByEpisodeId: pendingProgress ?? const {});
    final items = detail.episodes;
    if (detail.id != id ||
        detail.seasonNumber != seasonNumber ||
        detail.episodesPending ||
        data['episodes'] is! List ||
        items.length != catalogueEpisodeCount ||
        detail.catalogueEpisodeCount != catalogueEpisodeCount ||
        items.any((e) =>
            e.seasonNumber != seasonNumber ||
            e.id <= 0 ||
            e.episodeNumber <= 0) ||
        items.map((e) => e.id).toSet().length != items.length ||
        items.map((e) => e.episodeNumber).toSet().length != items.length) {
      throw StateError('Season details changed');
    }
    return withEpisodes(items);
  }

  TvSeason withEpisodes(List<TvEpisode> updated) => TvSeason(
      id: id,
      seasonNumber: seasonNumber,
      name: name,
      overview: overview,
      posterPath: posterPath,
      airDate: airDate,
      episodeCount: episodeCount,
      catalogueEpisodeCount: catalogueEpisodeCount,
      episodeCountConfirmed: episodeCountConfirmed,
      watchedEpisodeCount: updated.where((e) => e.watched).length,
      episodes: updated);

  factory TvSeason.fromJson(
    Map<String, dynamic> json, {
    Map<int, Map<String, dynamic>> progressByEpisodeId = const {},
  }) {
    final seasonNumber =
        _intValue(json['seasonNumber'] ?? json['season_number']) ?? 0;
    final localProgressByEpisodeId = {
      ...progressByEpisodeId,
      ..._episodeProgressByEpisodeId(
        json['progress'] ?? json['userProgress']?['progress'],
      ),
    };
    final episodes = _mapList(
      json['episodes'],
      (episodeJson) => TvEpisode.fromJson(
        episodeJson,
        progress: localProgressByEpisodeId[_intValue(episodeJson['id'])],
      ),
    );
    final watchedCountFromEpisodes =
        episodes.where((episode) => episode.watched).length;
    final resolvedEpisodeCount = _intValue(
          json['episodeCount'] ?? json['userProgress']?['episodeCount'],
        ) ??
        (episodes.isNotEmpty ? episodes.length : null);
    final seasonWatched = _boolValue(json['userProgress']?['watched']);
    return TvSeason(
      id: _intValue(json['id']) ?? seasonNumber,
      seasonNumber: seasonNumber,
      name: _stringValue(json['name']) ?? 'Season $seasonNumber',
      overview: _stringValue(json['overview']),
      posterPath: _stringValue(json['posterPath'] ?? json['poster_path']),
      airDate: _stringValue(json['airDate'] ?? json['air_date']),
      episodeCount: resolvedEpisodeCount,
      pendingProgress:
          json['episodesPending'] == true ? localProgressByEpisodeId : null,
      catalogueEpisodeCount: _intValue(json['catalogueEpisodeCount']),
      episodeCountConfirmed: _intValue(
              json['episodeCount'] ?? json['userProgress']?['episodeCount']) !=
          null,
      watchedEpisodeCount: _intValue(
            json['watchedEpisodeCount'] ??
                json['userProgress']?['watchedEpisodeCount'] ??
                json['userProgress']?['episodesWatched'] ??
                json['userProgress']?['watchedCount'],
          ) ??
          (seasonWatched == true && resolvedEpisodeCount != null
              ? resolvedEpisodeCount
              : watchedCountFromEpisodes),
      episodes: episodes,
    );
  }

  int get resolvedEpisodeCount =>
      episodeCount ?? (episodes.isNotEmpty ? episodes.length : 0);
}

class TvEpisode {
  final int id;
  final int seasonNumber;
  final int episodeNumber;
  final String name;
  final String? overview;
  final String? stillPath;
  final String? airDate;
  final int? runtime;
  final double? voteAverage;
  final bool watched;
  final DateTime? watchedAt;
  final double? userRating;
  final int watchCount;

  const TvEpisode({
    required this.id,
    required this.seasonNumber,
    required this.episodeNumber,
    required this.name,
    this.overview,
    this.stillPath,
    this.airDate,
    this.runtime,
    this.voteAverage,
    this.watched = false,
    this.watchedAt,
    this.userRating,
    this.watchCount = 0,
  });

  TvEpisode withWatched(bool value, DateTime? date) => TvEpisode(
      id: id,
      seasonNumber: seasonNumber,
      episodeNumber: episodeNumber,
      name: name,
      overview: overview,
      stillPath: stillPath,
      airDate: airDate,
      runtime: runtime,
      voteAverage: voteAverage,
      watched: value,
      watchedAt: date,
      userRating: userRating,
      watchCount: watchCount);

  factory TvEpisode.fromJson(
    Map<String, dynamic> json, {
    Map<String, dynamic>? progress,
  }) {
    final userState = json['userState'] is Map<String, dynamic>
        ? json['userState'] as Map<String, dynamic>
        : null;
    final effectiveProgress = progress ?? userState;
    return TvEpisode(
      id: _intValue(json['id']) ?? 0,
      seasonNumber:
          _intValue(json['seasonNumber'] ?? json['season_number']) ?? 0,
      episodeNumber:
          _intValue(json['episodeNumber'] ?? json['episode_number']) ?? 0,
      name: _stringValue(json['name'] ?? json['title']) ?? 'Episode',
      overview: _stringValue(json['overview']),
      stillPath: _stringValue(json['stillPath'] ?? json['still_path']),
      airDate: _stringValue(json['airDate'] ?? json['air_date']),
      runtime: _intValue(json['runtime']),
      voteAverage: _doubleValue(json['voteAverage'] ?? json['vote_average']),
      watched: _boolValue(json['watched'] ??
              json['isWatched'] ??
              effectiveProgress?['watched']) ??
          false,
      watchedAt: DateTime.tryParse(
          _stringValue(json['watchedAt'] ?? effectiveProgress?['watchedAt']) ??
              ''),
      userRating:
          _doubleValue(json['userRating'] ?? effectiveProgress?['rating']),
      watchCount: _intValue(
            json['watchCount'] ??
                json['timesWatched'] ??
                effectiveProgress?['watchCount'] ??
                effectiveProgress?['timesWatched'],
          ) ??
          0,
    );
  }
}

/// A read-only view of episode progress. Future episodes never contribute to
/// completion, even when an upstream total includes them.
class TvShowEpisodeProgress {
  TvShowEpisodeProgress(TvShow show, {DateTime? now})
      : _show = show,
        now = now ?? DateTime.now();

  final TvShow _show;
  final DateTime now;

  late final List<TvEpisode> allEpisodes = _allEpisodes(_show);
  late final List<TvEpisode> releasedEpisodes = allEpisodes
      .where((episode) => isReleased(episode))
      .toList(growable: false);

  bool isReleased(TvEpisode episode) {
    final airDate = DateTime.tryParse(episode.airDate ?? '');
    return airDate == null || !airDate.isAfter(now);
  }

  late final pending = _show.seasons.where((s) => s.episodesPending).toList();

  // Saved positions remain useful even before their public titles are loaded.
  // These lightweight records never enter the list of actionable episodes.
  Iterable<TvEpisode> get loggedEpisodes sync* {
    yield* allEpisodes.where((e) => e.watched);
    for (final season in pending) {
      for (final item in season.pendingProgress!.entries) {
        final number = _intValue(item.value['episodeNumber']);
        if (number == null || number <= 0 || item.value['watched'] != true) {
          continue;
        }
        yield TvEpisode(
            id: item.key,
            seasonNumber: season.seasonNumber,
            episodeNumber: number,
            name: '',
            watched: true,
            watchedAt:
                DateTime.tryParse(_stringValue(item.value['watchedAt']) ?? ''));
      }
    }
  }

  int get releasedCount => pending.isNotEmpty
      ? releasedEpisodes.length +
          pending.fold<int>(0, (n, s) => n + s.watchedEpisodeCount)
      : allEpisodes.isEmpty
          ? _show.resolvedEpisodeCount
          : releasedEpisodes.length;

  int get watchedCount {
    if (pending.isNotEmpty) {
      return releasedEpisodes.where((e) => e.watched).length +
          pending.fold<int>(0, (n, s) => n + s.watchedEpisodeCount);
    }
    if (releasedEpisodes.isNotEmpty) {
      return releasedEpisodes.where((episode) => episode.watched).length;
    }
    return (_show.watchedEpisodeCount ?? 0).clamp(0, releasedCount);
  }

  int get remainingCount =>
      (releasedCount - watchedCount).clamp(0, releasedCount);
  bool get hasStarted => watchedCount > 0;
  bool get isCaughtUp =>
      !pending.any(_hasGap) &&
      releasedCount > 0 &&
      watchedCount >= releasedCount;

  bool _hasGap(TvSeason season) =>
      season.resolvedEpisodeCount == 0 ||
      season.watchedEpisodeCount < season.resolvedEpisodeCount;
  bool _knownNext(TvEpisode episode) =>
      !pending.any((s) => s.seasonNumber < episode.seasonNumber && _hasGap(s));
  TvEpisode? get nextReleased => releasedEpisodes
      .where((episode) => !episode.watched && _knownNext(episode))
      .firstOrNull;
  TvEpisode? get nextScheduled => allEpisodes
      .where((episode) => !isReleased(episode) && _knownNext(episode))
      .firstOrNull;

  bool get watchedRecently => loggedEpisodes.any((episode) =>
      episode.watched &&
      episode.watchedAt != null &&
      !episode.watchedAt!.isAfter(now) &&
      now.difference(episode.watchedAt!) <= const Duration(days: 30));

  bool get hasNewEpisode {
    final next = nextReleased;
    if (next == null || !hasStarted) return false;
    final aired = DateTime.tryParse(next.airDate ?? '');
    return aired != null &&
        !aired.isAfter(now) &&
        now.difference(aired) <= const Duration(days: 7) &&
        releasedEpisodes.where((e) => !e.watched).every((e) {
          final date = DateTime.tryParse(e.airDate ?? '');
          return date != null &&
              now.difference(date) <= const Duration(days: 7);
        });
  }

  String get nextLabel {
    if (nextReleased != null) {
      if (hasNewEpisode) return 'New episode';
      if (!hasStarted) return 'Start watching';
      return watchedRecently ? 'Continue watching' : 'Up next';
    }
    if (isCaughtUp) {
      return _show.status == 'Ended' ? 'Show completed' : 'All caught up';
    }
    if (pending.any(_hasGap) && nextScheduled == null) return 'Your episodes';
    return nextScheduled != null
        ? 'Coming soon'
        : 'Episode details unavailable';
  }

  static List<TvEpisode> _allEpisodes(TvShow show) {
    final byId = <int, TvEpisode>{};
    for (final episode in show.episodes) {
      byId[episode.id] = episode;
    }
    for (final season in show.seasons) {
      for (final episode in season.episodes) {
        byId[episode.id] = episode;
      }
    }
    return byId.values.toList()
      ..sort((a, b) {
        final season = a.seasonNumber.compareTo(b.seasonNumber);
        return season != 0
            ? season
            : a.episodeNumber.compareTo(b.episodeNumber);
      });
  }
}

class TvShowCredit {
  final int id;
  final String name;
  final String? role;
  final String? character;
  final String? profilePath;

  const TvShowCredit({
    required this.id,
    required this.name,
    this.role,
    this.character,
    this.profilePath,
  });

  factory TvShowCredit.fromJson(Map<String, dynamic> json) {
    final person = json['person'] is Map<String, dynamic>
        ? json['person'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return TvShowCredit(
      id: _intValue(json['personId'] ?? person['id'] ?? json['id']) ?? 0,
      name: _stringValue(
            json['name'] ?? person['name'] ?? json['personName'],
          ) ??
          'Unknown',
      role: _stringValue(
        json['job'] ??
            json['role'] ??
            json['knownForDepartment'] ??
            person['department'],
      ),
      character: _stringValue(
        json['character'] ?? json['characterName'] ?? json['roleName'],
      ),
      profilePath: _stringValue(
        json['profilePath'] ??
            json['profileImage'] ??
            json['profile_path'] ??
            json['profileImgUrl'] ??
            person['profilePath'] ??
            person['profile_path'] ??
            person['profileImgUrl'],
      ),
    );
  }
}

class TvShowCredits {
  final bool hasMoreCast;
  final List<TvShowCredit> cast;
  final List<TvShowCredit> crew;

  const TvShowCredits({
    this.hasMoreCast = false,
    this.cast = const [],
    this.crew = const [],
  });

  factory TvShowCredits.fromJson(Map<String, dynamic> json) {
    return TvShowCredits(
      hasMoreCast: json['hasMoreCast'] as bool? ?? false,
      cast: _mapList(
          json['cast'] ?? json['castMembers'] ?? json['credits']?['cast'],
          TvShowCredit.fromJson),
      crew: _mapList(
          json['crew'] ?? json['crewMembers'] ?? json['credits']?['crew'],
          TvShowCredit.fromJson),
    );
  }
}

class TvShowFriendSummary {
  final int? reviewCount;
  final int friendCount;
  final int watchedCount;
  final int ratedCount;
  final int recommendedCount;
  final int favouriteCount;
  final int watchlistCount;
  final double? averageRating;
  final int followingCount;
  final String? highestName;
  final double? highestRating;
  final String? lowestName;
  final double? lowestRating;
  final List<TvShowFriend> friends;

  const TvShowFriendSummary({
    this.reviewCount,
    this.friendCount = 0,
    this.watchedCount = 0,
    this.ratedCount = 0,
    this.recommendedCount = 0,
    this.favouriteCount = 0,
    this.watchlistCount = 0,
    this.averageRating,
    this.followingCount = 0,
    this.highestName,
    this.highestRating,
    this.lowestName,
    this.lowestRating,
    this.friends = const [],
  });

  factory TvShowFriendSummary.fromJson(Map<String, dynamic> json) {
    return TvShowFriendSummary(
      reviewCount: _intValue(json['reviewCount']),
      friendCount: _intValue(json['friendCount']) ?? 0,
      watchedCount:
          _intValue(json['watchedCount'] ?? json['friendsWatched']) ?? 0,
      ratedCount: _intValue(json['ratedCount']) ??
          ((json['shouldIWatchThis']?['friends'] as Iterable?)?.length ?? 0),
      recommendedCount: _intValue(
            json['recommendedCount'] ??
                json['shouldIWatchThis']?['recommendedCount'],
          ) ??
          0,
      favouriteCount: _intValue(json['favouriteCount']) ?? 0,
      watchlistCount: _intValue(json['watchlistCount']) ?? 0,
      averageRating: _doubleValue(json['averageRating']),
      followingCount:
          _intValue(json['followingCount'] ?? json['friendsFollowing']) ?? 0,
      highestName:
          _stringValue(json['highestName'] ?? json['highest']?['name']),
      highestRating:
          _doubleValue(json['highestRating'] ?? json['highest']?['rating']),
      lowestName: _stringValue(json['lowestName'] ?? json['lowest']?['name']),
      lowestRating:
          _doubleValue(json['lowestRating'] ?? json['lowest']?['rating']),
      friends: _mapList(
        json['friends'] ?? json['shouldIWatchThis']?['friends'],
        TvShowFriend.fromJson,
      ),
    );
  }
}

class TvShowFriend {
  final ShowEpisodeProgress? episodeProgress;
  final List<String> profileBadges;
  final String userId;
  final String username;
  final ProfileAvatar? avatar;
  final bool watched;
  final bool favorited;
  final bool onWatchlist;
  final bool reviewed;
  final double? rating;
  final bool recommends;

  const TvShowFriend({
    this.episodeProgress,
    this.profileBadges = const [],
    required this.userId,
    required this.username,
    this.avatar,
    this.watched = false,
    this.favorited = false,
    this.onWatchlist = false,
    this.reviewed = false,
    this.rating,
    this.recommends = false,
  });

  factory TvShowFriend.fromJson(Map<String, dynamic> json) => TvShowFriend(
        episodeProgress: ShowEpisodeProgress.parse(json['episodeProgress']),
        profileBadges: ((json['profileBadges'] ??
                    json['user']?['profileBadges']) as List<dynamic>? ??
                const [])
            .map((badge) => badge.toString())
            .toList(),
        userId: _stringValue(json['userId']) ?? '',
        username: _stringValue(
              json['username'] ?? json['displayName'],
            ) ??
            'Friend',
        avatar: json['avatar'] is Map<String, dynamic>
            ? ProfileAvatar.fromJson(json['avatar'] as Map<String, dynamic>)
            : null,
        watched: json['watched'] == true || json['watchedAt'] != null,
        favorited: json['favorited'] == true,
        onWatchlist: json['onWatchlist'] == true,
        reviewed: json['reviewed'] == true,
        rating: _doubleValue(json['rating']),
        recommends: json['recommends'] == true,
      );
}

class TvShowFriendActivity {
  final String id;
  final String userName;
  final String action;
  final String? details;
  final double? rating;
  final String? createdAt;

  const TvShowFriendActivity({
    required this.id,
    required this.userName,
    required this.action,
    this.details,
    this.rating,
    this.createdAt,
  });

  factory TvShowFriendActivity.fromJson(Map<String, dynamic> json) {
    final user = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return TvShowFriendActivity(
      id: _stringValue(json['id']) ?? '',
      userName: _stringValue(
            user['firstName'] ?? user['username'] ?? json['userName'],
          ) ??
          'Friend',
      action: _stringValue(json['action'] ?? json['type']) ?? 'updated',
      details: _stringValue(json['details'] ?? json['message']),
      rating: _doubleValue(json['rating']),
      createdAt: _stringValue(json['createdAt']),
    );
  }
}

List<T> _mapList<T>(dynamic value, T Function(Map<String, dynamic>) mapper) {
  if (value is! Iterable) return const [];
  return value
      .whereType<Map<String, dynamic>>()
      .map(mapper)
      .toList(growable: false);
}

Map<int, Map<String, dynamic>> _episodeProgressByEpisodeId(dynamic value) {
  if (value is! Iterable) return const {};
  final entries = <int, Map<String, dynamic>>{};
  for (final item in value) {
    if (item is! Map<String, dynamic>) continue;
    final episodeId = _intValue(item['episodeId'] ?? item['episode']?['id']);
    if (episodeId == null) continue;
    entries[episodeId] = item;
  }
  return entries;
}

List<String> _stringList(dynamic value) {
  if (value is Iterable) {
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }
  final text = _stringValue(value);
  return text == null ? const [] : [text];
}

List<String> _nameList(dynamic value) {
  if (value is Iterable) {
    return value
        .map((item) {
          if (item is Map<String, dynamic>) {
            return _stringValue(item['name'] ?? item['title']);
          }
          return _stringValue(item);
        })
        .whereType<String>()
        .where((item) => item.trim().isNotEmpty)
        .toList(growable: false);
  }
  if (value is Map<String, dynamic>) {
    final name = _stringValue(value['name'] ?? value['title']);
    return name == null ? const [] : [name];
  }
  final text = _stringValue(value);
  return text == null ? const [] : [text];
}

List<String> _creatorNames(dynamic value) {
  if (value is Iterable) {
    final names = value
        .map((item) {
          if (item is Map<String, dynamic>) {
            final person = item['person'];
            if (person is Map<String, dynamic>) {
              return _stringValue(person['name']);
            }
            return _stringValue(item['name'] ?? item['title']);
          }
          return _stringValue(item);
        })
        .whereType<String>()
        .where((item) => item.trim().isNotEmpty)
        .toList(growable: false);
    if (names.isNotEmpty) return names;
  }
  return _nameList(value);
}

String? _stringValue(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

int? _intValue(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

double? _doubleValue(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

double? _ratingValue(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  final text = value.toString().trim();
  if (text.contains('/')) {
    return double.tryParse(text.split('/').first.trim());
  }
  if (text.endsWith('%')) {
    final percent = double.tryParse(text.replaceAll('%', '').trim());
    return percent == null ? null : percent / 10;
  }
  return double.tryParse(text);
}

bool? _boolValue(dynamic value) {
  if (value is bool) return value;
  if (value is String) return bool.tryParse(value);
  return null;
}

// Use the longest known episode duration rather than promising the shortest fits.
int? _episodeRuntime(Map<String, dynamic> json) {
  final values = <int>[
    for (final key in ['episodeRuntime', 'runtime'])
      if (_intValue(json[key]) case final int n when n > 0) n,
    for (final value in (json['episode_run_time'] ??
        json['episodeRunTime'] ??
        const []) as List)
      if (_intValue(value) case final int n when n > 0) n,
    for (final episode in (json['episodes'] as List? ?? const []))
      if (episode is Map)
        if (_intValue(episode['runtime']) case final int n when n > 0) n,
  ];
  return values.isEmpty ? null : (values..sort()).last;
}
