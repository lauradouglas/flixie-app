import 'package:flixie_app/core/api/api_client.dart';

/// Share the small, trailer-only response between the detail header and
/// film picker for the lifetime of one open plan. Never preload the plan list.
class PlanMovieTrailers {
  final _requests = <int, Future<List<String>>>{};

  Future<List<String>> forMovie(int id) =>
      _requests.putIfAbsent(id, () => _load(id));

  Future<List<String>> _load(int id) async {
    try {
      final data = await ApiClient.get('/movies/$id/trailers');
      if (data is! List) return const [];
      final keys = <String>[];
      for (final row in data) {
        if (row is! Map || (row['movieId'] != null && row['movieId'] != id)) {
          continue;
        }
        final key = row['key'];
        if (key is! String || key.trim().isEmpty) continue;
        if (row['official'] == true) {
          keys.insert(0, key);
        } else {
          keys.add(key);
        }
      }
      return keys;
    } catch (_) {
      // Trailer availability must never prevent opening or changing the plan.
      return const [];
    }
  }
}
