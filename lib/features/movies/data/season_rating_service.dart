import 'package:flixie_app/core/api/api_client.dart';
import '../models/season_rating.dart';

class SeasonRatingService {
  const SeasonRatingService();
  Future<SeasonRatings> load(int showId, {String? viewer}) async =>
      SeasonRatings.fromJson(await ApiClient.get(
              '/shows/$showId/season-ratings',
              queryParams: {if (viewer != null) 'userId': viewer})
          as Map<String, dynamic>);
  Future<double> save(int showId, int seasonNumber, double rating,
      {required String viewer}) async {
    final data = await ApiClient.put(
        '/shows/$showId/season-ratings/$seasonNumber',
        body: {'rating': rating, 'userId': viewer});
    return (data['rating'] as num).toDouble();
  }

  Future<void> remove(int showId, int seasonNumber,
      {required String viewer}) async {
    await ApiClient.delete('/shows/$showId/season-ratings/$seasonNumber',
        body: {'userId': viewer});
  }
}
