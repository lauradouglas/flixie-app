import 'package:flixie_app/core/api/collection_pages.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/models/activity_reaction.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'package:flixie_app/models/group.dart';
import 'package:flixie_app/models/group_insights.dart';
import 'package:flixie_app/models/group_member.dart';
import 'package:flixie_app/models/trending_groups.dart';
import 'package:flixie_app/models/group_watch_request.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/social/data/chat_service.dart';

export 'package:flixie_app/models/group_watch_request.dart'
    show WatchRequestFilter, WatchRequestStatus, WatchResponseDecision;

enum GroupView { planCounts, plans }

class GroupService {
  static Future<Group> createGroup(Map<String, dynamic> body) async {
    final data = await ApiClient.post('/groups', body: body);
    return Group.fromJson(data as Map<String, dynamic>);
  }

  static Future<Group> getGroup(String groupId) async {
    // Plans are loaded separately with the complete candidate/schedule data.
    final data = await ApiClient.get('/groups/$groupId',
        queryParams: {'view': 'roster'});
    if (data is Map && (data['members'] as List?)?.length == 500) {
      final members =
          await getCollection('/groups/$groupId/members', pageSize: 500);
      return Group.fromJson(
          {...Map<String, dynamic>.from(data), 'members': members});
    }
    return Group.fromJson(data as Map<String, dynamic>);
  }

  static Future<String?> requestDestination(String userId, String requestId,
      {required bool Function() current}) async {
    try {
      final data = await ApiClient.get(
          '/groups/user/$userId/request-destination/${Uri.encodeComponent(requestId)}');
      return (data as Map<String, dynamic>)['groupId'] as String?;
    } on ApiException catch (error) {
      if (error.statusCode != 404 && error.statusCode != 405) rethrow;
    }
    // Only servers without this route need the original lookup. Never use a
    // cached membership or retry a successful null result.
    if (!current()) return null;
    final groups = await getUserGroups(userId);
    for (final group in groups) {
      if (!current()) return null;
      final id = group.id;
      if (id == null || id.isEmpty) continue;
      final requests = await getGroupWatchRequests(id);
      if (requests.any((r) => r.id == requestId)) return id;
    }
    return null;
  }

  static Future<List<Group>> getUserGroups(String userId,
      {GroupView? view}) async {
    // An older server ignores page=true and returns the entire array.
    final data = await getCollection('/groups/user/$userId',
        fields: const ['items'],
        pageSize: view == null ? null : 100,
        queryParams: view == null ? {'page': 'true'} : {'view': view.name});
    final rows = ((data is Map ? data['items'] : data) as List)
        .cast<Map<String, dynamic>>();
    if (view == GroupView.plans) {
      // Group pages and the plans embedded in them advance independently.
      for (var start = 0; start < rows.length; start += 100) {
        final groups = rows.skip(start).take(100).toList();
        await _remainingPlans(userId, start, groups);
      }
    }
    return rows.map(Group.fromJson).toList();
  }

  static Future<void> _remainingPlans(
      String owner, int offset, List<Map<String, dynamic>> groups) async {
    final session = ApiClient.sessionGeneration;
    final plans = {
      for (final group in groups) group['id']: group['plans'] as List?
    };
    var received =
        plans.values.fold<int>(0, (sum, rows) => sum + (rows?.length ?? 0));
    final seen = {
      for (final rows in plans.values)
        for (final row in rows ?? []) row['id']
    };
    for (var planOffset = 100; received == 100; planOffset += 100) {
      final more = await ApiClient.get('/groups/user/$owner', queryParams: {
        'view': 'plans',
        'offset': '$offset',
        'planOffset': '$planOffset',
      });
      if (session != ApiClient.sessionGeneration ||
          more is! List ||
          more.length != groups.length) {
        throw StateError('Group selection changed');
      }
      received = 0;
      for (final group in more) {
        final target = plans[group['id']];
        if (target == null) throw StateError('Group selection changed');
        for (final row in group['plans'] as List) {
          if (!seen.add(row['id'])) continue;
          target.add(row);
          received++;
        }
      }
    }
  }

  static Future<TrendingGroupsResponse> getTrendingGroups({
    int limit = 5,
    int movieLimit = 4,
    String timeWindow = 'week',
  }) async {
    final data = await ApiClient.get(
      '/groups/trending',
      queryParams: {
        'limit': '$limit',
        'movieLimit': '$movieLimit',
        'timeWindow': timeWindow,
      },
    );
    return TrendingGroupsResponse.fromJson(data as Map<String, dynamic>);
  }

  static Future<Group> updateGroup(
      String groupId, Map<String, dynamic> body) async {
    final data = await ApiClient.put('/groups/$groupId', body: body);
    return Group.fromJson(data as Map<String, dynamic>);
  }

  static Future<void> deleteGroup(String groupId) async {
    await ApiClient.delete('/groups/$groupId');
  }

  static Future<void> addMember(String groupId, String userId) async {
    await ApiClient.post(
      '/groups/$groupId/members',
      body: {'userId': userId},
    );
  }

  static Future<void> removeMember(String groupId, String userId) async {
    await ApiClient.delete(
      '/groups/$groupId/members',
      body: [userId],
    );
  }

  static Future<void> sendGroupMessage(
      String groupId, Map<String, dynamic> body) async {
    await ApiClient.post('/groups/$groupId/messages', body: body);
  }

  static Future<List<dynamic>> getGroupMessages(String groupId) async {
    final data = await ApiClient.get('/groups/$groupId/messages');
    return data as List<dynamic>;
  }

  static Future<List<GroupMember>> getGroupMembers(String groupId) async {
    final data = await getCollection('/groups/$groupId/members', pageSize: 500);
    logger.d('[getGroupMembers] raw response: $data');
    return (data as List<dynamic>)
        .map((e) => GroupMember.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> addMembersToGroup(
      String groupId, List<Map<String, dynamic>> members,
      {String? inviterId}) async {
    final resolvedMembers = inviterId != null
        ? members.map((m) => {...m, 'inviterId': inviterId}).toList()
        : members;
    await ApiClient.post(
      '/groups/$groupId/members',
      body: {'members': resolvedMembers},
    );
  }

  static Future<void> removeMembersFromGroup(
      String groupId, List<String> memberIds) async {
    await ApiClient.delete(
      '/groups/$groupId/members',
      body: memberIds,
    );
  }

  static Future<void> updateRoleOfMemberInGroup(
      String groupId, String memberId, String roleId) async {
    await ApiClient.put(
      '/groups/$groupId/members/$memberId/role',
      body: {'roleId': roleId},
    );
  }

  static Future<void> updateMemberInviteStatus(
      String groupId, String memberId, String inviteStatus) async {
    await ApiClient.put(
      '/groups/$groupId/members/$memberId/inviteStatus',
      body: {'inviteStatus': inviteStatus},
    );
  }

  /// Create a watch request scoped to a known Firestore [conversationId].
  ///
  /// Returns the newly created [GroupWatchRequest].
  static Future<GroupWatchRequest> createConversationWatchRequest(
    String conversationId, {
    required String senderId,
    int? movieId,
    int? showId,
    String? movieTitle,
    String? moviePosterUrl,
    String? message,
    String? proposedDate,
    bool proposedDateOnly = false,
    String? locationType,
    String? locationLabel,
  }) async {
    final data = await ApiClient.post(
      '/conversations/$conversationId/watch-requests',
      body: {
        'senderId': senderId,
        if (movieId != null) 'movieId': movieId,
        if (showId != null) 'showId': showId,
        if (movieTitle != null) 'movieTitle': movieTitle,
        if (moviePosterUrl != null) 'moviePosterUrl': moviePosterUrl,
        if (message != null && message.isNotEmpty) 'message': message,
        if (proposedDate != null) 'proposedDate': proposedDate,
        'proposedDateOnly': proposedDateOnly,
        if (locationType != null && locationType.isNotEmpty)
          'locationType': locationType,
        if (locationLabel != null && locationLabel.isNotEmpty)
          'locationLabel': locationLabel,
      },
    );
    return GroupWatchRequest.fromJson(data as Map<String, dynamic>);
  }

  /// Legacy fallback: POST /groups/:groupId/send-request
  ///
  /// Use [createConversationWatchRequest] when a [conversationId] is available.
  /// Returns the raw response map, which may contain [conversationId] and
  /// [watchRequest] fields from the updated backend.
  static Future<Map<String, dynamic>?> sendWatchRequest(
    String groupId,
    String userId,
    String message,
    String mediaType,
    int mediaId, {
    List<int>? candidateMovieIds,
    String? proposedDate,
    bool proposedDateOnly = false,
    String? location,
  }) async {
    final data = await ApiClient.post(
      '/groups/$groupId/send-request',
      body: {
        'userId': userId,
        'message': message,
        'mediaType': mediaType,
        'mediaId': mediaId,
        if (candidateMovieIds != null && candidateMovieIds.isNotEmpty)
          'candidateMovieIds': candidateMovieIds,
        if (proposedDate != null) 'proposedDate': proposedDate,
        'proposedDateOnly': proposedDateOnly,
        if (location != null && location.isNotEmpty) 'location': location,
      },
    );
    if (data is Map<String, dynamic>) return data;
    return null;
  }

  /// Legacy: update a member's response on a watch request.
  ///
  /// Prefer [respondToWatchRequest] when a [conversationId] is available.
  static Future<void> updateWatchRequestForMember(
    String requestId,
    String memberId,
    String response,
    String status,
  ) async {
    await ApiClient.put(
      '/groups/request/$requestId/response',
      body: {'memberId': memberId, 'response': response, 'status': status},
    );
  }

  static Future<GroupWatchRequest> proposeWatchPlanSchedule(
    String requestId,
    String userId, {
    required String proposedFor,
    bool dateOnly = false,
    String? location,
  }) async {
    final data = await ApiClient.post(
      '/groups/request/$requestId/schedule-proposals',
      body: {
        'userId': userId,
        'proposedFor': proposedFor,
        'dateOnly': dateOnly,
        if (location != null && location.isNotEmpty) 'location': location,
      },
    );
    return GroupWatchRequest.fromJson(data as Map<String, dynamic>);
  }

  static Future<GroupWatchRequest> respondToWatchPlanSchedule(
    String requestId,
    String proposalId,
    String userId,
    String decision,
  ) async {
    final data = await ApiClient.post(
      '/groups/request/$requestId/schedule-proposals/$proposalId/respond',
      body: {'userId': userId, 'decision': decision},
    );
    return GroupWatchRequest.fromJson(data as Map<String, dynamic>);
  }

  static Future<GroupWatchRequest> finalizeWatchPlanSchedule(
    String requestId,
    String proposalId,
    String userId,
    String decision,
  ) async {
    final data = await ApiClient.post(
      '/groups/request/$requestId/schedule-proposals/$proposalId/finalize',
      body: {'userId': userId, 'decision': decision},
    );
    return GroupWatchRequest.fromJson(data as Map<String, dynamic>);
  }

  static Future<GroupWatchRequest> acceptInitialWatchPlanSchedule(
    String requestId,
    String userId,
  ) async {
    final data = await ApiClient.post(
      '/groups/request/$requestId/schedule-proposals/initial/accept',
      body: {'userId': userId},
    );
    return GroupWatchRequest.fromJson(data as Map<String, dynamic>);
  }

  /// Save the movies this member would watch in a group Watch Plan.
  static Future<GroupWatchRequest> saveWatchPlanChoices(
    String requestId,
    String userId,
    List<String> candidateIds,
  ) async {
    final data = await ApiClient.put(
      '/groups/request/$requestId/candidate-choices',
      body: {'userId': userId, 'candidateIds': candidateIds},
    );
    return GroupWatchRequest.fromJson(data as Map<String, dynamic>);
  }

  /// Add a movie option to an accepted group Watch Plan.
  static Future<GroupWatchRequest> addWatchPlanCandidate(
    String requestId,
    String userId,
    int movieId,
  ) async {
    final data = await ApiClient.post(
      '/groups/request/$requestId/candidates',
      body: {'userId': userId, 'movieId': movieId},
    );
    return GroupWatchRequest.fromJson(data as Map<String, dynamic>);
  }

  /// Remove a suggested title from a group Watch Plan.
  static Future<GroupWatchRequest> removeWatchPlanCandidate(
    String requestId,
    String userId,
    String candidateId,
  ) async {
    final data = await ApiClient.delete(
      '/groups/request/$requestId/candidates/$candidateId',
      body: {'userId': userId},
    );
    return GroupWatchRequest.fromJson(data as Map<String, dynamic>);
  }

  /// Lock the final movie for a group Watch Plan. Creator only.
  static Future<GroupWatchRequest> selectWatchPlanMovie(
    String requestId,
    String userId,
    String candidateId,
  ) async {
    final data = await ApiClient.post(
      '/groups/request/$requestId/select-candidate',
      body: {'userId': userId, 'candidateId': candidateId},
    );
    return GroupWatchRequest.fromJson(data as Map<String, dynamic>);
  }

  /// Re-open final movie selection for the Watch Plan creator.
  static Future<GroupWatchRequest> reopenWatchPlanMovieSelection(
    String requestId,
    String userId,
  ) async {
    final data = await ApiClient.post(
      '/groups/request/$requestId/reopen-candidate-selection',
      body: {'userId': userId},
    );
    return GroupWatchRequest.fromJson(data as Map<String, dynamic>);
  }

  static Future<GroupRequestMessage> addMessageToRequest(
    String requestId,
    String userId,
    String message,
  ) async {
    final data = await ApiClient.post(
      '/groups/request/$requestId/message',
      body: {'userId': userId, 'message': message},
    );
    return GroupRequestMessage.fromJson(data as Map<String, dynamic>);
  }

  static Future<void> sendFriendRequestsToGroupMembers(
    String groupId,
    String userId,
    String message,
  ) async {
    await ApiClient.post(
      '/groups/$groupId/send-friend-requests',
      body: {'userId': userId, 'message': message},
    );
  }

  static Future<void> updateGroupVisibility(
      String groupId, String visibility) async {
    await ApiClient.put(
      '/groups/$groupId/visibility',
      body: {'visibility': visibility},
    );
  }

  static Future<void> updateGroupRequestMessageVotes(
    String messageId,
    bool upVote,
    bool downVote,
  ) async {
    await ApiClient.put(
      '/groups/request/message/$messageId/votes',
      body: {'upVote': upVote, 'downVote': downVote},
    );
  }

  static Future<List<HomeGroupWatchPlan>> getHomeGroupWatchPlans(
      {String? requestScope}) async {
    final data = await ApiClient.get('/groups/home/watch-plans',
        requestScope: requestScope);
    return (data['groups'] as List).expand((raw) {
      final group = Group(
          id: raw['id'] as String, name: raw['name'] as String, ownerId: '');
      return (raw['watchRequests'] as List).map((request) => HomeGroupWatchPlan(
          group,
          GroupWatchRequest.fromJson(
              Map<String, dynamic>.from(request as Map))));
    }).toList(growable: false);
  }

  static Future<List<GroupWatchRequest>> getGroupWatchRequests(String groupId,
      {String? requestScope}) async {
    final data = await getCollection('/groups/$groupId/requests',
        pageSize: 50, requestScope: requestScope);
    return (data as List<dynamic>)
        .map((e) => GroupWatchRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Fetch watch requests for a conversation with an optional [filter] and
  /// [userId].
  static Future<List<GroupWatchRequest>> getConversationWatchRequests(
    String conversationId, {
    WatchRequestFilter filter = WatchRequestFilter.active,
    String? userId,
  }) async {
    final params = <String, String>{'filter': filter.apiValue};
    if (userId != null && userId.isNotEmpty) params['userId'] = userId;
    final data = await ApiClient.get(
      '/conversations/$conversationId/watch-requests',
      queryParams: params,
    );
    return (data as List<dynamic>)
        .map((e) => GroupWatchRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /conversations/:conversationId/watch-requests/:requestId/responses
  ///
  /// The new endpoint expects lowercase decision values
  /// ("accepted"|"declined"|"maybe"), so [decision.apiValue] is lowercased
  /// here. The legacy [updateWatchRequestForMember] endpoint uses uppercase.
  static Future<void> respondToWatchRequest(
    String conversationId,
    String requestId,
    String userId,
    WatchResponseDecision decision, {
    String? message,
    bool suppressNotification = false,
  }) async {
    await ApiClient.post(
      '/conversations/$conversationId/watch-requests/$requestId/responses',
      body: {
        'userId': userId,
        'decision': decision.apiValue.toLowerCase(),
        if (message != null && message.isNotEmpty) 'message': message,
        if (suppressNotification) 'suppressNotification': true,
      },
    );
  }

  /// Log a group plan using its actual conversation, including plans loaded
  /// from the Postgres group list rather than from a chat.
  static Future<GroupWatchRequest> logGroupWatchPlan(
    GroupWatchRequest request,
    String userId, {
    String? conversationId,
    bool watched = true,
    int? rating,
    bool? recommended,
    String? reviewText,
    String? watchedAt,
    bool? watchedAtCinema,
  }) async {
    var resolvedId = conversationId ?? request.conversationId;
    if (resolvedId == null || resolvedId.isEmpty) {
      final conversation = await ChatService.getOrCreateGroupConversation(
        creatorId: userId,
        pgGroupId: request.groupId,
        // The server uses the group's authoritative name and accepted members.
        name: '',
        memberIds: const [],
      );
      resolvedId = conversation.id;
    }
    return completeWatchRequest(
      resolvedId,
      request.id,
      userId,
      watched: watched,
      rating: rating,
      recommended: recommended,
      reviewText: reviewText,
      watchedAt: watchedAt,
      watchedAtCinema: watchedAtCinema,
    );
  }

  /// PATCH /conversations/:conversationId/watch-requests/:requestId/complete
  static Future<GroupWatchRequest> completeWatchRequest(
    String conversationId,
    String requestId,
    String userId, {
    bool watched = true,
    int? rating,
    bool? recommended,
    String? reviewText,
    String? watchedAt,
    bool? watchedAtCinema,
  }) async {
    final data = await ApiClient.patch(
      '/conversations/$conversationId/watch-requests/$requestId/complete',
      body: {
        'userId': userId,
        'watched': watched,
        if (watched && rating != null) 'rating': rating,
        if (watched && recommended != null) 'recommended': recommended,
        if (watched && reviewText != null && reviewText.isNotEmpty)
          'reviewText': reviewText,
        if (watched && watchedAt != null) 'watchedAt': watchedAt,
        if (watched && watchedAtCinema != null)
          'watchedAtCinema': watchedAtCinema,
      },
    );
    final request = GroupWatchRequest.fromJson(data as Map<String, dynamic>);
    if (watched &&
        request.analyticsContentType == 'movie' &&
        request.mediaId != null) {
      MovieRatingPrivacy.instance.ratingSaved(userId, request.mediaId!, rating);
    }
    return request;
  }

  /// PATCH /conversations/:conversationId/watch-requests/:requestId/cancel
  static Future<void> cancelWatchRequest(
    String conversationId,
    String requestId,
    String userId,
  ) async {
    await ApiClient.patch(
      '/conversations/$conversationId/watch-requests/$requestId/cancel',
      body: {'userId': userId},
    );
  }

  /// PATCH /conversations/:conversationId/watch-requests/:requestId/schedule
  static Future<GroupWatchRequest> scheduleWatchRequest(
    String conversationId,
    String requestId, {
    required String userId,
    required String? scheduledFor,
    String? location,
  }) async {
    final data = await ApiClient.patch(
      '/conversations/$conversationId/watch-requests/$requestId/schedule',
      body: {
        'userId': userId,
        'scheduledFor': scheduledFor,
        if (location != null && location.trim().isNotEmpty)
          'location': location.trim(),
      },
    );
    return GroupWatchRequest.fromJson(data as Map<String, dynamic>);
  }

  static Future<void> deleteWatchRequest(
    String groupId,
    String requestId,
    String userId,
  ) async {
    await ApiClient.delete(
      '/groups/$groupId/requests/$requestId',
      body: {'userId': userId},
    );
  }

  static Future<Map<String, ActivityReactionSummary>> getActivityReactions(
      String groupId) async {
    final data =
        await ApiClient.get('/groups/$groupId/activity/reactions') as Map;
    return data.map((key, value) => MapEntry(
        key.toString(),
        ActivityReactionSummary.fromJson(
            Map<String, dynamic>.from(value as Map))));
  }

  static Future<ActivityReactionSummary> setActivityReaction(
      String groupId, ActivityListItem item, String? reaction) async {
    final data =
        await ApiClient.put('/groups/$groupId/activity/reactions', body: {
      'activityId': item.id,
      'activityType': item.type.value,
      'reaction': reaction,
    });
    return ActivityReactionSummary.fromJson(
        Map<String, dynamic>.from(data as Map));
  }

  static Future<GroupActivityFeed> getGroupActivityFeed(String groupId) async {
    final data = await ApiClient.get('/groups/$groupId/activity/feed') as Map;
    return GroupActivityFeed(
      items: (data['items'] as List)
          .map((item) =>
              ActivityListItem.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList(),
      reactions: (data['reactions'] as Map).map((key, value) => MapEntry(
          key.toString(),
          ActivityReactionSummary.fromJson(
              Map<String, dynamic>.from(value as Map)))),
      reactionsUnavailable: data['reactionsUnavailable'] == true,
    );
  }

  static Future<List<ActivityListItem>> getGroupActivity(String groupId) async {
    final data = await ApiClient.get('/groups/$groupId/activity');
    // Preserve the server's stable score ordering among equal timestamps.
    return (data as List)
        .map((item) =>
            ActivityListItem.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  static Future<GroupInsightsResponse> getGroupInsights(
    String groupId, {
    String? timeWindow,
    int? limit,
  }) async {
    final queryParams = <String, String>{
      if (timeWindow != null && timeWindow.isNotEmpty) 'timeWindow': timeWindow,
      if (limit != null) 'limit': '$limit',
    };
    final data = await ApiClient.get(
      '/groups/$groupId/insights',
      queryParams: queryParams.isEmpty ? null : queryParams,
    );
    return GroupInsightsResponse.fromJson(data as Map<String, dynamic>);
  }
}

class GroupActivityFeed {
  const GroupActivityFeed(
      {required this.items,
      required this.reactions,
      this.reactionsUnavailable = false});
  final List<ActivityListItem> items;
  final Map<String, ActivityReactionSummary> reactions;
  final bool reactionsUnavailable;
}

/// Compact Home data must never be installed in the full-detail request cache.
class HomeGroupWatchPlan {
  const HomeGroupWatchPlan(this.group, this.request);
  final Group group;
  final GroupWatchRequest request;
}
