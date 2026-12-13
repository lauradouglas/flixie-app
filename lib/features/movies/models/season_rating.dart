enum SeasonRatingAudience { community, friends, you }

class SeasonScore {
  const SeasonScore({this.average, this.count = 0});
  final double? average;
  final int count;
  factory SeasonScore.fromJson(Map<String, dynamic> json) => SeasonScore(
      average: (json['average'] as num?)?.toDouble(),
      count: (json['count'] as num?)?.toInt() ?? 0);
}

class SeasonRating {
  const SeasonRating(
      {required this.seasonId,
      required this.seasonNumber,
      required this.name,
      required this.canRate,
      this.airDate,
      this.releaseStatus = 'unknown',
      this.community = const SeasonScore(),
      this.friends = const SeasonScore(),
      this.userRating});
  final int seasonId, seasonNumber;
  final String name, releaseStatus;
  final String? airDate;
  final bool canRate;
  final SeasonScore community, friends;
  final double? userRating;

  factory SeasonRating.fromJson(Map<String, dynamic> json) => SeasonRating(
      seasonId: (json['seasonId'] as num).toInt(),
      seasonNumber: (json['seasonNumber'] as num).toInt(),
      name: json['name'] as String,
      canRate: json['canRate'] == true,
      airDate: json['airDate'] as String?,
      releaseStatus: json['releaseStatus'] as String? ?? 'unknown',
      community:
          SeasonScore.fromJson(json['community'] as Map<String, dynamic>),
      friends: json['friends'] is Map<String, dynamic>
          ? SeasonScore.fromJson(json['friends'] as Map<String, dynamic>)
          : const SeasonScore(),
      userRating: (json['userRating'] as num?)?.toDouble());

  SeasonScore score(SeasonRatingAudience audience) => switch (audience) {
        SeasonRatingAudience.community => community,
        SeasonRatingAudience.friends => friends,
        SeasonRatingAudience.you =>
          SeasonScore(average: userRating, count: userRating == null ? 0 : 1),
      };

  SeasonRating withUserRating(double? value) => SeasonRating(
      seasonId: seasonId,
      seasonNumber: seasonNumber,
      name: name,
      canRate: canRate,
      airDate: airDate,
      releaseStatus: releaseStatus,
      community: community,
      friends: friends,
      userRating: value);
}

class SeasonRatings {
  const SeasonRatings(
      {required this.showId,
      required this.seasons,
      this.minimumCommunityRatings = 3});
  final int showId, minimumCommunityRatings;
  final List<SeasonRating> seasons;
  factory SeasonRatings.fromJson(Map<String, dynamic> json) => SeasonRatings(
      showId: (json['showId'] as num).toInt(),
      minimumCommunityRatings:
          (json['minimumCommunityRatings'] as num?)?.toInt() ?? 3,
      seasons: List.unmodifiable((json['seasons'] as List)
          .map((value) => SeasonRating.fromJson(value as Map<String, dynamic>))
          .where((s) => s.seasonNumber > 0)
          .toList()
        ..sort((a, b) => a.seasonNumber.compareTo(b.seasonNumber))));
  SeasonRatings withRating(int seasonNumber, double? rating) => SeasonRatings(
      showId: showId,
      minimumCommunityRatings: minimumCommunityRatings,
      seasons: List.unmodifiable(seasons.map((s) =>
          s.seasonNumber == seasonNumber ? s.withUserRating(rating) : s)));
}
