enum DiscoveryReaction { interested, notForMe, skip }

class DiscoveryFilm {
  const DiscoveryFilm(
      {required this.movieId,
      required this.title,
      required this.posterPath,
      required this.overview,
      this.year,
      this.genres = const [],
      this.revision});
  final int movieId;
  final String title, posterPath, overview;
  final int? year;
  final List<String> genres;
  final String? revision;
  String get metadata => [if (year != null) '$year', ...genres].join(' · ');
  String get hook {
    final words = overview.split(RegExp(r'\s+'));
    return words.length > 34 ? '${words.take(34).join(' ')}…' : overview;
  }

  factory DiscoveryFilm.fromJson(Map<String, dynamic> json) => DiscoveryFilm(
      movieId: (json['movieId'] as num).toInt(),
      title: json['title'] as String,
      posterPath: json['posterPath'] as String,
      overview: json['overview'] as String,
      year: (json['year'] as num?)?.toInt(),
      genres: List<String>.from(json['genres'] as List? ?? []),
      revision: json['revision'] as String?);
}

class DiscoveryReceipt {
  const DiscoveryReceipt({required this.revision});
  final String revision;
}
