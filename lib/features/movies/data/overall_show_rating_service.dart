import 'show_service.dart';

class OverallShowRating {
  const OverallShowRating({this.score, this.recommendation});
  final int? score;
  final String? recommendation;
}

/// The existing overall-series score, independent of season ratings.
class OverallShowRatingService {
  const OverallShowRatingService();
  Future<OverallShowRating> load(int showId, String viewer) async {
    final value = await ShowService.getUserShowRating(showId, viewer);
    return OverallShowRating(
        score: (value?['rating'] as num?)?.toInt(),
        recommendation: value?['recommendation'] as String?);
  }

  Future<void> save(int showId, String viewer, int score,
      {String? recommendation}) async {
    await ShowService.addShowRating(showId, viewer, score,
        recommendation: recommendation);
  }
}
