import '../../../models/movie_watch_entry.dart';
import '../../profile/data/user_service.dart';
import '../../../core/api/api_client.dart';
import '../models/discovery_film.dart';

class TasteSwipeService {
  const TasteSwipeService();
  Future<MovieWatchEntry> logWatch(
          String userId, LogMovieWatchRequest request) =>
      UserService.logMovieWatch(userId, request);

  Future<List<DiscoveryFilm>> pool(String userId) async {
    final json = await ApiClient.get('/users/$userId/taste-swipes');
    return (json['items'] as List)
        .map((r) => DiscoveryFilm.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<DiscoveryReceipt> react(
      String userId, int movieId, DiscoveryReaction reaction,
      {required String operationId,
      required String? expectedRevision,
      bool undo = false}) async {
    final json = await ApiClient.put(
        '/users/$userId/taste-swipes/$movieId${undo ? '/undo' : ''}',
        body: {
          'operationId': operationId,
          'expectedRevision': expectedRevision,
          if (!undo)
            'choice': reaction == DiscoveryReaction.interested
                ? 'INTERESTED'
                : 'NOT_FOR_ME',
        });
    return DiscoveryReceipt(revision: json['revision'] as String);
  }
}
