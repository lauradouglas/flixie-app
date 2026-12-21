import 'package:flixie_app/models/movie_list_membership.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/core/api/api_client.dart';

/// Injectable access metadata boundary using the existing list API.
class MovieListDetailService {
  const MovieListDetailService();
  Future<({String id, String visibility})> updateVisibility(
      String listId, String visibility) async {
    final saved = await ApiClient.patch(
        '/users/me/lists/${Uri.encodeComponent(listId)}/visibility',
        body: {'visibility': visibility});
    final data = saved as Map<String, dynamic>;
    return (id: data['id'] as String, visibility: data['visibility'] as String);
  }

  Future<MovieListMembership> members(String ownerId, String listId) async {
    try {
      return await UserService.getMovieListMembers(ownerId, listId);
    } on ApiException catch (error) {
      if (!const [403, 404].contains(error.statusCode)) rethrow;
      return UserService.getReadableMovieListSummary(ownerId, listId);
    }
  }

  Future<User> owner(String ownerId) => UserService.getUserById(ownerId);
}
