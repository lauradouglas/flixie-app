import 'package:flixie_app/core/api/api_client.dart';
import 'season_rating_service.dart';
import '../models/season_rating_reminder.dart';

class SeasonRatingReminderService {
  const SeasonRatingReminderService();
  Future<SeasonRatingReminder?> check(
      String owner, SeasonRatingReminder pending) async {
    final data = await ApiClient.get(
        '/shows/${pending.showId}/season-ratings/${pending.seasonNumber}/reminder',
        queryParams: {'userId': owner});
    if (data is! Map ||
        data['showId'] != pending.showId ||
        data['seasonNumber'] != pending.seasonNumber ||
        data['eligible'] is! bool) {
      throw const FormatException('Invalid season reminder');
    }
    if (data['eligible'] != true) return null;
    return SeasonRatingReminder(
        showId: pending.showId,
        seasonNumber: pending.seasonNumber,
        showTitle: data['showTitle'] as String,
        posterPath: data['posterPath'] as String? ?? pending.posterPath,
        episodeIds: pending.episodeIds,
        completedAt: pending.completedAt);
  }

  Future<void> save(String owner, int showId, int season, double rating) async {
    await const SeasonRatingService()
        .save(showId, season, rating, viewer: owner);
  }
}
