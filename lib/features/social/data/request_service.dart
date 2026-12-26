import 'package:flixie_app/core/api/collection_pages.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/models/group_watch_request.dart';
import 'package:flixie_app/models/watch_request.dart';
import 'package:flixie_app/core/api/api_client.dart';

class RequestService {
  /// Direct plans live outside the conversation watch-request collection.
  static Future<GroupWatchRequest> getChatWatchPlan(
      String id, String userId) async {
    final data = await ApiClient.get('/watch-requests/$id/state',
        queryParams: {'userId': userId});
    return chatPlanFromState(Map<String, dynamic>.from(data as Map), userId);
  }

  static GroupWatchRequest chatPlanFromState(
      Map<String, dynamic> state, String userId) {
    final request = Map<String, dynamic>.from(state['request'] as Map);
    final participants = (request['participants'] as List? ?? const [])
        .whereType<Map>()
        .map((p) {
      final user = p['user'] as Map?;
      return <String, dynamic>{
        ...Map<String, dynamic>.from(p),
        'memberId': user?['id'] ?? p['userId'] ?? p['responderId'],
        'responder': user,
        'status': p['status'] ?? p['response'] ?? 'PENDING',
      };
    }).toList();
    final mine = participants.where((p) => p['memberId'] == userId).firstOrNull;
    return GroupWatchRequest.fromJson({
      ...request,
      'movie': request['movie'] ?? request['show'],
      'responses': participants,
      if (mine != null &&
          ['ACCEPTED', 'DECLINED', 'MAYBE']
              .contains(mine['status'].toString().toUpperCase()))
        'currentUserResponse': mine['status'],
    });
  }

  static Future<Map<String, dynamic>?> sendRequest(
      Map<String, dynamic> body) async {
    final data = await ApiClient.post('/requests', body: body);
    if (data is Map<String, dynamic>) {
      return data;
    }
    return null;
  }

  static Future<void> respondToDirectWatchPlan(
      String requestId, WatchResponseDecision decision) {
    return updateRequest(requestId, decision.apiValue);
  }

  static Future<void> updateRequest(String requestId, String status,
      {String? message, bool acceptProposedTime = true}) async {
    await ApiClient.post('/requests/update', body: {
      'id': requestId,
      'status': status,
      'acceptProposedTime': acceptProposedTime,
      if (message != null && message.isNotEmpty) 'message': message,
    });
  }

  static Future<WatchRequestState> getWatchRequestState({
    required String watchRequestId,
    required String userId,
    Object? requestScope,
  }) async {
    final data = await ApiClient.get(
      '/watch-requests/$watchRequestId/state',
      queryParams: {'userId': userId},
      requestScope: requestScope,
    );
    return WatchRequestState.fromJson(data as Map<String, dynamic>);
  }

  static Future<WatchRequestState> proposeWatchSchedule({
    required String watchRequestId,
    required String userId,
    required DateTime proposedFor,
    bool dateOnly = false,
    String? message,
    String? location,
  }) async {
    final data = await ApiClient.post(
      '/watch-requests/$watchRequestId/schedule-proposals',
      body: {
        'userId': userId,
        'proposedFor': proposedFor.toUtc().toIso8601String(),
        'dateOnly': dateOnly,
        if (message != null && message.trim().isNotEmpty)
          'message': message.trim(),
        if (location != null && location.trim().isNotEmpty)
          'location': location.trim(),
      },
    );
    final result = Map<String, dynamic>.from(data as Map);
    final request = Map<String, dynamic>.from(result['request'] as Map);
    return WatchRequestState(
      request: WatchRequest.fromJson(request),
      needsWatchConfirmation: false,
      hasCurrentUserLoggedWatch: false,
    );
  }

  static Future<WatchRequestState> respondToWatchScheduleProposal({
    required String watchRequestId,
    required String proposalId,
    required String userId,
    required String decision,
  }) async {
    final data = await ApiClient.patch(
      '/watch-requests/$watchRequestId/schedule-proposals/$proposalId/respond',
      body: {
        'userId': userId,
        'decision': decision,
      },
    );
    final result = Map<String, dynamic>.from(data as Map);
    final request = Map<String, dynamic>.from(result['request'] as Map);
    return WatchRequestState(
      request: WatchRequest.fromJson(request),
      needsWatchConfirmation: false,
      hasCurrentUserLoggedWatch: false,
    );
  }

  static Future<WatchRequestState> confirmWatchRequest({
    required String watchRequestId,
    required String userId,
    required bool watched,
    int? rating,
    String? reviewText,
    String? watchedAt,
    bool? recommended,
    String? watchComment,
    bool? watchedAtCinema,
    bool publishReview = false,
    bool containsSpoilers = false,
  }) async {
    await ApiClient.post(
      '/watch-requests/$watchRequestId/watch-confirmations',
      body: {
        'userId': userId,
        'watched': watched,
        if (watched) 'rating': rating,
        if (watched && reviewText != null) 'reviewText': reviewText.trim(),
        if (watched) 'watchedAt': watchedAt,
        if (watched && watchedAtCinema != null)
          'watchedAtCinema': watchedAtCinema,
        'publishReview': publishReview,
        if (watched && publishReview) 'watchComment': watchComment,
        'containsSpoilers': containsSpoilers,
        if (watched) 'recommended': recommended,
      },
    );
    final state = await getWatchRequestState(
        watchRequestId: watchRequestId, userId: userId);
    if (watched &&
        state.request.showId == null &&
        state.request.movieId != null) {
      MovieRatingPrivacy.instance
          .ratingSaved(userId, state.request.movieId!, rating);
    }
    return state;
  }

  static Future<WatchRequestState> addWatchPlanCandidate({
    required String watchRequestId,
    required String userId,
    int? movieId,
    int? showId,
  }) async {
    await ApiClient.post('/watch-requests/$watchRequestId/candidates', body: {
      'userId': userId,
      if (movieId != null) 'movieId': movieId,
      if (showId != null) 'showId': showId,
    });
    return getWatchRequestState(watchRequestId: watchRequestId, userId: userId);
  }

  static Future<WatchRequestState> removeWatchPlanCandidate({
    required String watchRequestId,
    required String userId,
    required String candidateId,
  }) async {
    await ApiClient.delete(
      '/watch-requests/$watchRequestId/candidates/$candidateId',
      body: {'userId': userId},
    );
    return getWatchRequestState(watchRequestId: watchRequestId, userId: userId);
  }

  static Future<WatchRequestState> submitWatchPlanChoices({
    required String watchRequestId,
    required String userId,
    required List<String> candidateIds,
  }) async {
    await ApiClient.put('/watch-requests/$watchRequestId/candidate-choices',
        body: {'userId': userId, 'candidateIds': candidateIds});
    return getWatchRequestState(watchRequestId: watchRequestId, userId: userId);
  }

  static Future<WatchRequestState> selectWatchPlanCandidate({
    required String watchRequestId,
    required String userId,
    required String candidateId,
  }) async {
    await ApiClient.post('/watch-requests/$watchRequestId/select-candidate',
        body: {'userId': userId, 'candidateId': candidateId});
    return getWatchRequestState(watchRequestId: watchRequestId, userId: userId);
  }

  static Future<WatchRequestState> reopenWatchPlanMovieChoices({
    required String watchRequestId,
    required String userId,
  }) async {
    await ApiClient.post(
      '/watch-requests/$watchRequestId/reopen-candidate-selection',
      body: {'userId': userId},
    );
    return getWatchRequestState(watchRequestId: watchRequestId, userId: userId);
  }

  static Future<WatchRequest> scheduleWatchRequest({
    required String watchRequestId,
    required String userId,
    required DateTime? scheduledFor,
    String? location,
  }) async {
    final data = await ApiClient.patch(
      '/watch-requests/$watchRequestId/schedule',
      body: {
        'userId': userId,
        'scheduledFor': scheduledFor?.toUtc().toIso8601String(),
        if (location != null && location.trim().isNotEmpty)
          'location': location.trim(),
      },
    );
    return WatchRequest.fromJson(data as Map<String, dynamic>);
  }

  static Future<WatchRequest> updateWatchRequestLocation({
    required String watchRequestId,
    required String userId,
    required String location,
  }) async {
    final data = await ApiClient.patch(
      '/watch-requests/$watchRequestId/schedule',
      body: {
        'userId': userId,
        'locationOnly': true,
        'location': location.trim(),
      },
    );
    return WatchRequest.fromJson(data as Map<String, dynamic>);
  }

  static Future<WatchRequest> completeWatchRequest({
    required String watchRequestId,
    required String userId,
    int? rating,
    String? reviewText,
  }) async {
    final data = await ApiClient.patch(
      '/watch-requests/$watchRequestId/complete',
      body: {
        'userId': userId,
        if (rating != null) 'rating': rating,
        if (reviewText != null && reviewText.trim().isNotEmpty)
          'reviewText': reviewText.trim(),
      },
    );
    final request = WatchRequest.fromJson(data as Map<String, dynamic>);
    if (request.showId == null && request.movieId != null) {
      MovieRatingPrivacy.instance.ratingSaved(userId, request.movieId!, rating);
    }
    return request;
  }

  static Future<void> deleteWatchRequest({
    required String watchRequestId,
    required String userId,
  }) async {
    await ApiClient.delete(
      '/watch-requests/$watchRequestId',
      body: {'userId': userId},
    );
  }

  static Future<List<WatchRequest>> getWatchRequests(
    String userId, {
    bool includeHomeState = false,
    bool activeOnly = false,
    String? requestScope,
  }) async {
    dynamic data;
    try {
      // Fetch both sides of every request in one call. In particular, a plan
      // the current person just sent is still PENDING, but must be visible in
      // their Planning section straight away.
      data = await getCollection(
          '/requests/$userId/all${activeOnly ? '?activeOnly=true' : ''}${includeHomeState ? '${activeOnly ? '&' : '?'}homeOnly=true' : ''}',
          pageSize: 100,
          requestScope: requestScope);
    } on ApiException catch (e) {
      if (e.statusCode == 404) return [];
      rethrow;
    }
    final requests = <Future<WatchRequest>>[];
    for (final item in data as List<dynamic>) {
      final json = item as Map<String, dynamic>;
      final request = WatchRequest.fromJson(json);
      if (!request.isWatchRequest) continue;
      if (activeOnly &&
          (request.isTerminal ||
              const ['CANCELLED', 'DECLINED']
                  .contains(request.normalizedScheduleStatus) ||
              const ['WATCHED', 'NOT_WATCHED']
                  .contains(request.normalizedWatchedStatus))) {
        continue;
      }
      // New servers include the complete Home state in the list. Retain the
      // detail fallback during rollout, including when proposals are empty.
      if (includeHomeState &&
          !(json['scheduleProposals'] is List &&
              json['watchConfirmations'] is List &&
              json['candidates'] is List)) {
        requests.add(getWatchRequestState(
          watchRequestId: request.id,
          userId: userId,
        ).then((state) => state.request).catchError((_) => request));
      } else {
        requests.add(Future.value(request));
      }
    }
    return Future.wait(requests);
  }
}
