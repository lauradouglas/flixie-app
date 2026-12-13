import 'package:flixie_app/core/api/api_client.dart';
import '../models/rewatch_reflection.dart';

class RewatchReflectionService {
  const RewatchReflectionService();
  Future<List<RewatchReflection>> load(String userId, int movieId) async {
    final data =
        await ApiClient.get('/users/$userId/movie/$movieId/reflections')
            as Map<String, dynamic>;
    return (data['items'] as List)
        .map((item) =>
            RewatchReflection.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> save(String userId, String watchEntryId,
      String previousWatchEntryId, String body) async {
    await ApiClient.put('/users/$userId/movie/watches/$watchEntryId/reflection',
        body: {
          'previousWatchEntryId': previousWatchEntryId,
          'body': body,
        });
  }
}
