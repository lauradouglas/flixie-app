import 'package:flixie_app/core/api/collection_pages.dart';
import 'package:flixie_app/features/recommendations/models/endorsement_changes.dart';
import 'package:flixie_app/models/friend.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'package:flixie_app/models/profile_avatar.dart';
import 'package:flixie_app/models/friend_media_interaction.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/social/data/request_service.dart';

class FriendService {
  static Future<FriendsData> getFriends(String userId) async {
    final data = await getCollection('/friends/$userId',
        fields: const ['friendships', 'pendingFriends', 'requestedFriends'],
        pageSize: 500,
        count: (page) => (page['friendships'] as List?)?.length == 500
            ? 500
            : ((page['pendingFriends'] as List?)?.length ?? 0) +
                ((page['requestedFriends'] as List?)?.length ?? 0));
    return FriendsData.fromJson(data as Map<String, dynamic>);
  }

  static Future<void> addFriend(String userId, String friendId) async {
    await ApiClient.post(
      '/friends',
      body: {'userId': userId, 'friendId': friendId},
    );
  }

  static Future<void> removeFriend(String userId, String friendId) async {
    // The API deliberately scopes deletion to the authenticated user's
    // friendship edge. This removes the friendship; it does not block either
    // person or prevent a future friend request.
    await ApiClient.delete('/friends/$userId/friend/$friendId');
    EndorsementChanges.instance.friendshipChanged(userId);
  }

  static Future<void> sendFriendRequest(Map<String, dynamic> body) async {
    await RequestService.sendRequest(body);
  }

  static Future<List<FriendRequest>> getRequests(String userId) async {
    final data = await ApiClient.get('/requests/$userId');
    return (data as List<dynamic>)
        .map((e) => FriendRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> updateRequest(String requestId, String status,
      {String response = ''}) async {
    await ApiClient.post('/requests/update', body: {
      'id': requestId,
      'status': status,
      'response': response,
    });
  }

  static Future<List<ActivityListItem>> getFriendsActivityLists(
    String userId, {
    int days = 30,
    int limit = 100,
    FriendsData? cachedFriends,
  }) async {
    final data = await ApiClient.get(
      '/friends/$userId/activity-lists?days=$days&limit=$limit',
    );
    var activities = (data as List<dynamic>)
        .map((e) => ActivityListItem.fromJson(e as Map<String, dynamic>))
        .toList();

    if (activities.any((activity) => activity.avatar == null)) {
      try {
        final friends = cachedFriends ?? await getFriends(userId);
        final avatarsByUserId = <String, ProfileAvatar?>{
          for (final friendship in friends.friendships)
            if (friendship.friendUser != null)
              friendship.friendUser!.id: friendship.friendUser!.avatar,
        };
        activities = activities
            .map((activity) => activity.avatar != null
                ? activity
                : activity.copyWith(avatar: avatarsByUserId[activity.userId]))
            .toList();
      } catch (_) {
        // Activity remains usable with the initials fallback if friend
        // enrichment is temporarily unavailable.
      }
    }
    activities.sort((left, right) {
      final leftDate = DateTime.tryParse(left.timestamp);
      final rightDate = DateTime.tryParse(right.timestamp);
      if (leftDate == null && rightDate == null) return 0;
      if (leftDate == null) return 1;
      if (rightDate == null) return -1;
      return rightDate.compareTo(leftDate);
    });
    return activities;
  }

  static Future<List<FriendMediaInteraction>> getFriendsMovieInteractions(
    String userId,
    int movieId,
  ) async {
    final data = await ApiClient.get(
      '/friends/$userId/interactions/movie/$movieId',
    );
    return (data as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(FriendMediaInteraction.fromJson)
        .where(
            (interaction) => interaction.onWatchlist || interaction.favourited)
        .toList(growable: false);
  }

  static Future<List<FriendMediaInteraction>> getFriendsShowInteractions(
      String userId, int showId) async {
    final data =
        await ApiClient.get('/friends/$userId/interactions/show/$showId');
    return (data as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(FriendMediaInteraction.fromJson)
        .where(
            (interaction) => interaction.onWatchlist || interaction.favourited)
        .toList(growable: false);
  }
}
