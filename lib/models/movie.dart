import 'package:flixie_app/models/genre.dart';
import 'package:flixie_app/models/movie_video.dart';
import 'package:flixie_app/models/review.dart';

class Movie {
  final int id;
  final String title;
  final String? releaseDate;
  final String? overview;
  final String? posterPath;
  final String? backdropPath;
  final double? popularity;
  final double? voteAverage;
  final int? voteCount;
  final double? tmdbVoteAverage;
  final int? tmdbVoteCount;
  final int? runtime;
  final String? tagline;
  final String? status;
  final String? originalLanguage;
  final int? budget;
  final List<Genre>? genres;
  final List<MovieVideo>? videos;
  final String? imdbId;
  final String? homepage;
  final String? instagramId;
  final String? twitterId;
  final Map<String, dynamic>? collection;
  final List<Review>? reviews;

  const Movie({
    required this.id,
    required this.title,
    this.releaseDate,
    this.overview,
    this.posterPath,
    this.backdropPath,
    this.popularity,
    this.voteAverage,
    this.voteCount,
    this.tmdbVoteAverage,
    this.tmdbVoteCount,
    this.runtime,
    this.tagline,
    this.status,
    this.originalLanguage,
    this.budget,
    this.genres,
    this.videos,
    this.imdbId,
    this.homepage,
    this.instagramId,
    this.twitterId,
    this.collection,
    this.reviews,
  });

  bool get usesFlixScore =>
      (voteCount ?? 0) >= 20 &&
      voteAverage != null &&
      voteAverage! > 0 &&
      voteAverage! <= 10;
  double? get displayScore {
    if (usesFlixScore) return voteAverage;
    final score = tmdbVoteAverage;
    return score != null && score.isFinite && score > 0 && score <= 10
        ? score
        : null;
  }

  String get displayScoreSource => usesFlixScore ? 'FlixScore' : 'TMDB';

  factory Movie.fromJson(Map<String, dynamic> json) {
    return Movie(
      id: json['id'] as int,
      title: _stringOrFallback(
        json['title'] ?? json['name'] ?? json['originalTitle'],
        fallback: 'Untitled',
      ),
      releaseDate: _nullableString(json['releaseDate']),
      overview: _nullableString(json['overview']),
      posterPath: _cleanImagePath(json['posterPath']),
      backdropPath:
          _cleanImagePath(json['backdropPath'] ?? json['backdropUrl']),
      popularity: _parseDouble(json['popularity']),
      voteAverage: _parseDouble(json['voteAverage']),
      voteCount: _parseInt(json['voteCount']),
      tmdbVoteAverage: _parseDouble(json['tmdbVoteAverage']),
      tmdbVoteCount: _parseInt(json['tmdbVoteCount']),
      runtime: _parseInt(json['runtime']),
      tagline: _nullableString(json['tagline']),
      status: _nullableString(json['status']),
      originalLanguage: _nullableString(
          json['originalLanguage'] ?? json['original_language']),
      budget: _parseInt(json['budget']),
      genres: json['genres'] != null
          ? (json['genres'] as List<dynamic>)
              .map((e) => Genre.fromJson(e as Map<String, dynamic>))
              .toList()
          : null,
      videos: json['videos'] != null
          ? (json['videos'] as List<dynamic>)
              .map((e) => MovieVideo.fromJson(e as Map<String, dynamic>))
              .toList()
          : null,
      imdbId: _nullableString(json['imdbId']),
      homepage: _nullableString(json['homepage']),
      instagramId: _nullableString(json['instagramId']),
      twitterId: _nullableString(json['twitterId']),
      collection: json['collection'] as Map<String, dynamic>?,
      reviews: json['reviews'] != null
          ? (json['reviews'] as List<dynamic>)
              .map((e) => Review.fromJson(e as Map<String, dynamic>))
              .toList()
          : null,
    );
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static String? _cleanImagePath(dynamic value) {
    if (value is! String) return null;
    final cleaned = value.trim();
    return cleaned.isEmpty ? null : cleaned;
  }

  static String? _nullableString(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  static String _stringOrFallback(dynamic value, {required String fallback}) {
    return _nullableString(value) ?? fallback;
  }

  Movie copyWith({
    int? id,
    String? title,
    String? releaseDate,
    String? overview,
    String? posterPath,
    String? backdropPath,
    double? popularity,
    double? voteAverage,
    int? voteCount,
    double? tmdbVoteAverage,
    int? tmdbVoteCount,
    int? runtime,
    String? tagline,
    String? status,
    String? originalLanguage,
    int? budget,
    List<Genre>? genres,
    List<MovieVideo>? videos,
    String? imdbId,
    String? homepage,
    String? instagramId,
    String? twitterId,
    Map<String, dynamic>? collection,
    List<Review>? reviews,
  }) {
    return Movie(
      id: id ?? this.id,
      title: title ?? this.title,
      releaseDate: releaseDate ?? this.releaseDate,
      overview: overview ?? this.overview,
      posterPath: posterPath ?? this.posterPath,
      backdropPath: backdropPath ?? this.backdropPath,
      popularity: popularity ?? this.popularity,
      voteAverage: voteAverage ?? this.voteAverage,
      voteCount: voteCount ?? this.voteCount,
      tmdbVoteAverage: tmdbVoteAverage ?? this.tmdbVoteAverage,
      tmdbVoteCount: tmdbVoteCount ?? this.tmdbVoteCount,
      runtime: runtime ?? this.runtime,
      tagline: tagline ?? this.tagline,
      status: status ?? this.status,
      originalLanguage: originalLanguage ?? this.originalLanguage,
      budget: budget ?? this.budget,
      genres: genres ?? this.genres,
      videos: videos ?? this.videos,
      imdbId: imdbId ?? this.imdbId,
      homepage: homepage ?? this.homepage,
      instagramId: instagramId ?? this.instagramId,
      twitterId: twitterId ?? this.twitterId,
      collection: collection ?? this.collection,
      reviews: reviews ?? this.reviews,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'releaseDate': releaseDate,
      'overview': overview,
      'posterPath': posterPath,
      'backdropPath': backdropPath,
      'collection': collection,
      'popularity': popularity,
      'voteAverage': voteAverage,
      'voteCount': voteCount,
      'tmdbVoteAverage': tmdbVoteAverage,
      'tmdbVoteCount': tmdbVoteCount,
      'runtime': runtime,
      'tagline': tagline,
      'status': status,
      'originalLanguage': originalLanguage,
      'genres': genres?.map((e) => e.toJson()).toList(),
      'videos': videos?.map((e) => e.toJson()).toList(),
    };
  }
}
