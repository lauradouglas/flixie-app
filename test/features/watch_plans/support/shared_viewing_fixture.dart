import 'package:flixie_app/models/watch_request.dart';

WatchRequest sharedViewingFixture({
  String viewer = 'viewer',
  bool logged = true,
  bool knownDate = true,
  bool backdrop = false,
  DateTime? scheduledFor,
  List<Map<String, dynamic>>? confirmations,
}) =>
    WatchRequest.fromJson({
      'id': 'shared-alien',
      'requesterId': viewer,
      'recipientId': 'jamie',
      'status': 'ACCEPTED',
      'type': 'MOVIE_WATCH_REQUEST',
      'lightweight': true,
      'movieId': 348,
      'movie': {
        'id': 348,
        'title': 'Alien',
        if (backdrop) 'backdropPath': '/alien-backdrop.jpg'
      },
      'requester': {
        'id': viewer,
        'username': 'Casey',
        'profileBadges': ['OG_USER']
      },
      'recipient': {
        'id': 'jamie',
        'username': 'Jamie',
        'profileBadges': ['EARLY_ADOPTER']
      },
      'participants': [
        {
          'user': {
            'id': 'robin',
            'username': 'Robin',
            'profileBadges': ['FOUNDER']
          },
          'response': 'ACCEPTED'
        },
      ],
      'scheduledFor': scheduledFor?.toUtc().toIso8601String(),
      'scheduleStatus': scheduledFor == null ? 'NONE' : 'AGREED',
      'watchConfirmations': confirmations ??
          [
            if (logged)
              {
                'id': 'casey-log',
                'userId': viewer,
                'watched': true,
                'confirmedAt': '2026-11-13T10:00:00Z',
                'watchEntry': {
                  'watchedAt': knownDate ? '2026-11-12T12:00:00Z' : null
                },
              },
          ],
    });
