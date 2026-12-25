import 'package:flixie_app/features/recommendations/models/friend_endorsement.dart';

class MovieShort {
  bool get isShow => const {'SHOW', 'TV'}.contains(mediaType?.toUpperCase());

  /// Namespace Home membership/selection to avoid movie and show ID collisions.
  int get homeKey => isShow ? -id : id;

  final int id;
  final String name;
  final String? originalLanguage;
  final String? poster;
  final String? backdropPath;
  final int? runtime;
  final List<String> genres;
  final String? releaseDate;
  final String? overview;
  final String? tagline;
  final Trailer? trailer;
  final String? mediaType;
  final double? voteAverage;
  final double? popularity;
  final double? recommendationScore;
  final List<String> recommendationReasons;
  final List<String> recommendationSourceTypes;
  final bool previouslyWatched;
  final List<FriendEndorsement> friendEndorsements;
  final double socialBoost;

  const MovieShort({
    required this.id,
    required this.name,
    this.originalLanguage,
    this.poster,
    this.backdropPath,
    this.runtime,
    this.genres = const [],
    this.releaseDate,
    this.overview,
    this.tagline,
    this.trailer,
    this.mediaType,
    this.voteAverage,
    this.popularity,
    this.recommendationScore,
    this.recommendationReasons = const [],
    this.recommendationSourceTypes = const [],
    this.previouslyWatched = false,
    this.friendEndorsements = const [],
    this.socialBoost = 0,
  });

  factory MovieShort.fromJson(Map<String, dynamic> json) {
    String? stringValue(dynamic value) {
      if (value == null) return null;
      final str = value.toString();
      return str.isEmpty ? null : str;
    }

    final backdrop =
        json['backdropPath'] ?? json['backdrop_path'] ?? json['backdropUrl'];
    final minutes = json['runtime'];
    final genres = json['genres'];
    return MovieShort(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      name: (json['name'] ?? json['title']) as String,
      originalLanguage:
          stringValue(json['originalLanguage'] ?? json['original_language']),
      poster: stringValue(
          json['poster'] ?? json['posterPath'] ?? json['poster_path']),
      backdropPath: backdrop is String && backdrop.trim().isNotEmpty
          ? backdrop.trim()
          : null,
      runtime: minutes is int && minutes > 0 ? minutes : null,
      genres: genres is List
          ? genres
              .whereType<String>()
              .map((name) => name.trim())
              .where((name) => name.isNotEmpty)
              .toList(growable: false)
          : const [],
      releaseDate: stringValue(json['releaseDate'] ?? json['release_date']),
      overview: json['overview'] as String?,
      tagline: stringValue(json['tagline']),
      trailer: json['trailer'] != null
          ? Trailer.fromJson(json['trailer'] as Map<String, dynamic>)
          : null,
      mediaType: stringValue(json['mediaType'] ?? json['media_type']),
      voteAverage:
          ((json['voteAverage'] ?? json['vote_average']) as num?)?.toDouble(),
      popularity: (json['popularity'] as num?)?.toDouble(),
      recommendationScore: (json['score'] as num?)?.toDouble(),
      recommendationReasons: (json['reasons'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .where((reason) => reason.trim().isNotEmpty)
          .toList(growable: false),
      recommendationSourceTypes:
          (json['sourceTypes'] as List<dynamic>? ?? const [])
              .whereType<String>()
              .toList(growable: false),
      friendEndorsements: FriendEndorsement.parse(json['friendEndorsements']),
      socialBoost: (json['socialBoost'] as num?)?.toDouble() ?? 0,
      previouslyWatched: json['previouslyWatched'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'originalLanguage': originalLanguage,
      'poster': poster,
      if (backdropPath != null) 'backdropPath': backdropPath,
      if (runtime != null) 'runtime': runtime,
      if (genres.isNotEmpty) 'genres': genres,
      'releaseDate': releaseDate,
      'overview': overview,
      'tagline': tagline,
      'trailer': trailer?.toJson(),
      'mediaType': mediaType,
      'voteAverage': voteAverage,
      'popularity': popularity,
      'score': recommendationScore,
      'reasons': recommendationReasons,
      'sourceTypes': recommendationSourceTypes,
      'previouslyWatched': previouslyWatched,
      'friendEndorsements': friendEndorsements.map((e) => e.toJson()).toList(),
      'socialBoost': socialBoost,
    };
  }
}

class Trailer {
  final String? iso6391;
  final String? iso31661;
  final String? name;
  final String? key;
  final String? site;
  final int? size;
  final String? type;
  final bool? official;
  final String? publishedAt;
  final String? id;

  const Trailer({
    this.iso6391,
    this.iso31661,
    this.name,
    this.key,
    this.site,
    this.size,
    this.type,
    this.official,
    this.publishedAt,
    this.id,
  });

  factory Trailer.fromJson(Map<String, dynamic> json) {
    return Trailer(
      iso6391: json['iso_639_1'] as String?,
      iso31661: json['iso_3166_1'] as String?,
      name: json['name'] as String?,
      key: json['key'] as String?,
      site: json['site'] as String?,
      size: json['size'] as int?,
      type: json['type'] as String?,
      official: json['official'] as bool?,
      publishedAt: json['published_at'] as String?,
      id: json['id'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'iso_639_1': iso6391,
      'iso_3166_1': iso31661,
      'name': name,
      'key': key,
      'site': site,
      'size': size,
      'type': type,
      'official': official,
      'published_at': publishedAt,
      'id': id,
    };
  }
}
