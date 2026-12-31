import 'package:flixie_app/core/analytics/detail_source.dart';

/// Unified plans also carry watchPlanId for older clients. Resolve them before
/// interpreting that field as a legacy direct or group request.
String? unifiedWatchPlanNotificationPath(Map<String, dynamic>? data) {
  final simplePlanId = data?['simplePlanId']?.toString();
  final id = simplePlanId ?? data?['watchPlanId']?.toString();
  if (id == null || !RegExp(r'^[A-Za-z0-9_-]{1,100}$').hasMatch(id)) {
    return null;
  }
  // watchPlanId alone is ambiguous. Only use it for a unified plan when
  // the notification explicitly links to that same plan.
  final path = '/plans/$id';
  return simplePlanId != null || data?['route'] == path ? path : null;
}

String notificationDeepLinkPath(Map<String, dynamic> data) {
  if (data['type'] == 'CLOSE_FRIEND_REQUEST') return '/notifications';
  if (data['type'] == 'CLOSE_FRIEND_ACTIVITY') {
    final actor = data['actorId'],
        item = data['itemId'],
        owner = data['recipientId'];
    final safe = RegExp(r'^[A-Za-z0-9_-]{1,128}$');
    if (actor is! String ||
        !safe.hasMatch(actor) ||
        owner is! String ||
        !safe.hasMatch(owner) ||
        item is! String ||
        !safe.hasMatch(item)) {
      return '/notifications';
    }
    final year = int.tryParse(data['year']?.toString() ?? '');
    final page = switch (data['event']) {
      'WATCHLIST_RECOMMENDED' => 'recommendations',
      'SAVE_TOGETHER' ||
      'CONFIRM_WATCH' ||
      'SAVE_ACCEPTED' ||
      'WATCH_CONFIRMED' =>
        'together',
      'RECAP_REVIEW' ||
      'RECAP_APPROVED' when year != null && year >= 1888 && year <= 9999 =>
        'recap',
      'CLOSE_FRIEND_ACCEPTED' ||
      'CLOSE_FRIEND_DECLINED' ||
      'WATCHLIST_RECOMMENDATION_ACCEPTED' ||
      'WATCHLIST_RECOMMENDATION_DECLINED' =>
        'profile',
      _ => null
    };
    if (page == null) return '/notifications';
    if (page == 'profile') return '/friends/$actor';
    return Uri(path: '/notifications/close-friends/$page', queryParameters: {
      'owner': owner,
      'friend': actor,
      'item': item,
      if (page == 'recap') 'year': '$year'
    }).toString();
  }
  if (data['type'] == 'EPISODE_MESSAGE') {
    final id = data['episodeThreadId'];
    return id is String && RegExp(r'^[A-Za-z0-9_-]{1,100}$').hasMatch(id)
        ? '/episode-messages/$id'
        : '/episode-messages';
  }
  final planPath = unifiedWatchPlanNotificationPath(data);
  if (planPath != null) return planPath;
  final route = data['route']?.toString();
  final type = (data['type']?.toString() ?? '').toUpperCase();
  // Let a later month's check-in reopen the picker even if the old receipt is
  // still on screen. Native and FCM taps for the same send resolve identically.
  if (type == 'RETURN_PROMPT' &&
      (route == '/profile/diary?checkIn=log' ||
          route == '/watchlist?checkIn=log')) {
    final day = data['checkInDay'];
    if (day is String && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day)) {
      return '$route&day=$day';
    }
  }
  if (type == 'COMMUNITY_INVITE') {
    final invitation = data['invitationId']?.toString() ?? '';
    return RegExp(r'^[A-Za-z0-9_-]{1,100}$').hasMatch(invitation)
        ? '/private-communities?invitation=$invitation'
        : '/private-communities';
  }
  final category = (data['category']?.toString() ?? '').toUpperCase();
  final groupId = data['groupId']?.toString();
  final friendId = data['friendId']?.toString();
  final senderId = data['senderId']?.toString();
  final routeGroupId = _groupIdFromRoute(route);
  final routeChatId = _chatIdFromRoute(route);
  final routeTab = Uri.tryParse(route ?? '')?.queryParameters['tab'];
  final requestId = _watchRequestId(data, route, type);

  // Older clients use the safe `route`; this client also knows Community.
  final communityRoute = data['communityRoute']?.toString();
  if ((type == 'COMMUNITY_REACTION' ||
          type == 'COMMUNITY_REPLY' ||
          (type == 'LIST_SHARED' && category == 'COMMUNITY')) &&
      communityRoute != null &&
      (communityRoute == '/community/people' ||
          RegExp(r'^/genre-communities/-?[0-9]+/discussions/[^/?#]+(?:\?reply=[^&#]+)?$')
              .hasMatch(communityRoute) ||
          RegExp(r'^/community/posts/[^/?#]+/(movie-review|show-review|movie-list-added|movie-rating|show-rating)/[^/?#]+$')
              .hasMatch(communityRoute))) {
    return communityRoute;
  }

  if (type == 'GROUP_MESSAGE' ||
      type == 'MESSAGE' ||
      type == 'TEXT' ||
      type == 'IMAGE') {
    if (routeGroupId != null && routeTab == 'chat') {
      return '/groups/$routeGroupId?tab=chat';
    }
    final targetGroupId = groupId ?? routeGroupId;
    if (targetGroupId != null && targetGroupId.isNotEmpty) {
      return '/groups/$targetGroupId?tab=chat';
    }
  }

  if (type == 'DIRECT_MESSAGE') {
    if (routeChatId != null && routeChatId.isNotEmpty) {
      return '/chat/$routeChatId';
    }
    final targetChatId = friendId ?? senderId;
    if (targetChatId != null && targetChatId.isNotEmpty) {
      return '/chat/$targetChatId';
    }
  }

  // Older lifecycle pushes used an API-style `/conversations/...` route that
  // has never been an app route. Prefer the request's dedicated full-page
  // route whenever the payload identifies a watch request.
  if ((category == 'WATCH_PLAN' || requestId != null) &&
      requestId != null &&
      requestId.isNotEmpty) {
    final targetGroupId = groupId ?? routeGroupId;
    if (targetGroupId != null && targetGroupId.isNotEmpty) {
      return '/groups/$targetGroupId?tab=requests&requestId=$requestId';
    }
    return '/watch-requests/$requestId';
  }

  // An invited user is not yet a group member. Keep them at the notification
  // card that contains the explicit Accept / Decline decision instead of
  // opening the group's member-only surface.
  if (type == 'GROUP_INVITE') return '/notifications';

  if (route != null && route.startsWith('/')) {
    return _attributeNotificationDetailRoute(route);
  }

  if ((type == 'MOVIE_WATCH_REQUEST' ||
          type == 'SHOW_WATCH_REQUEST' ||
          type == 'GROUP_REQUEST') &&
      groupId != null &&
      groupId.isNotEmpty) {
    return '/groups/$groupId?tab=requests';
  }

  if (type == 'LIST_SHARED' && data['listId'] != null) {
    return '/movie-lists/${Uri.encodeComponent(data['listId'].toString())}';
  }
  if (type == 'REFERRAL_JOINED' && (friendId ?? senderId) != null) {
    return '/friends/${Uri.encodeComponent((friendId ?? senderId)!)}';
  }

  if (type == 'FRIEND_REQUEST' && friendId != null && friendId.isNotEmpty) {
    return '/friends/$friendId';
  }

  return '/notifications';
}

String _attributeNotificationDetailRoute(String route) {
  final uri = Uri.tryParse(route);
  if (uri == null || uri.pathSegments.length < 2) return route;
  if (!const {'movies', 'shows', 'people'}.contains(uri.pathSegments.first)) {
    return route;
  }
  return uri.replace(queryParameters: {
    ...uri.queryParameters,
    'source': DetailSource.notification.value,
  }).toString();
}

String? _watchRequestId(
  Map<String, dynamic> data,
  String? route,
  String type,
) {
  final canonical = data['watchPlanId']?.toString();
  if (canonical != null && canonical.isNotEmpty) return canonical;
  final explicit = data['watchRequestId']?.toString();
  if (explicit != null && explicit.isNotEmpty) return explicit;

  const watchTypes = {
    'MOVIE_WATCH_REQUEST',
    'SHOW_WATCH_REQUEST',
    'GROUP_REQUEST',
    'WATCH_REQUEST',
    'NEW_WATCH_REQUEST',
    'REQUEST_ACCEPTED',
    'REQUEST_DECLINED',
    'DATETIME_PROPOSED',
    'DATETIME_ACCEPTED',
    'DATETIME_DECLINED',
    'REQUEST_SCHEDULED',
    'REQUEST_RESCHEDULED',
    'LOCATION_CHANGED',
    'REQUEST_CANCELLED',
    'MOVIE_SELECTED',
    'EVERYONE_RATED',
    'ALL_PARTICIPANTS_LOGGED',
  };
  final requestId = data['requestId']?.toString();
  if (watchTypes.contains(type) && requestId != null && requestId.isNotEmpty) {
    return requestId;
  }

  if (route == null || !route.startsWith('/conversations/')) return null;
  return Uri.tryParse(route)?.queryParameters['watchRequestId'];
}

String? _groupIdFromRoute(String? route) {
  if (route == null || route.isEmpty || !route.startsWith('/')) return null;
  final uri = Uri.tryParse(route);
  if (uri == null || uri.pathSegments.length < 2) return null;
  if (uri.pathSegments[0] != 'groups') return null;
  final id = uri.pathSegments[1];
  return id.isEmpty ? null : id;
}

String? _chatIdFromRoute(String? route) {
  if (route == null || route.isEmpty || !route.startsWith('/')) return null;
  final uri = Uri.tryParse(route);
  if (uri == null || uri.pathSegments.length < 2) return null;
  if (uri.pathSegments[0] != 'chat') return null;
  final id = uri.pathSegments[1];
  return id.isEmpty ? null : id;
}
