import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'season_rating_service.dart';
import '../models/season_rating.dart';

class SeasonRatingReminderService {
  const SeasonRatingReminderService();
  static int _read = 0;
  Future<TvShow> show(String owner, int showId) async =>
      TvShow.fromJson(await ApiClient.get('/shows/id/$showId',
              queryParams: {
                'userId': owner,
                'includeFriendSummary': 'false',
                'includeTrailers': 'false',
              },
              requestScope: 'season-reminder-show:${_read++}')
          as Map<String, dynamic>);
  Future<SeasonRatings> ratings(String owner, int showId) async =>
      SeasonRatings.fromJson(await ApiClient.get(
              '/shows/$showId/season-ratings',
              queryParams: {'userId': owner},
              requestScope: 'season-reminder-ratings:${_read++}')
          as Map<String, dynamic>);
  Future<void> save(String owner, int showId, int season, double rating) async {
    await const SeasonRatingService()
        .save(showId, season, rating, viewer: owner);
  }
}
