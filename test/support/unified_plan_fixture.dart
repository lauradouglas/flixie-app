import 'dart:async';
import 'package:flixie_app/features/watch_plans/data/unified_watch_plan_service.dart';
import 'package:flixie_app/features/watch_plans/models/unified_watch_plan.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/group.dart';
import 'package:flixie_app/models/group_member.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watch_provider.dart';

/// Fictional transport responses for widget/native interaction checks. Backend
/// policy and SQL journeys are tested separately; this is not a policy oracle.
Map<String, dynamic> unifiedPlanJson(
        {String reply = 'joined',
        bool dateOnly = false,
        bool timed = false,
        bool solo = false,
        bool images = false}) =>
    {
      'id': 'example-plan',
      'revision': 1,
      'version': 1,
      'ownerId': 'viewer',
      'status': 'active',
      'groupName': null,
      'groupId': null,
      'arranged': false,
      'confirmed': true,
      'confirmedFor': ['viewer', if (!solo) 'jamie'],
      'originalId': null,
      'movies': [348],
      'selectedMovieId': 348,
      'votes': {
        'viewer': [348]
      },
      'films': [
        {
          'id': 348,
          'title': 'Alien',
          'posterPath': images
              ? 'http://127.0.0.1:8773/assets/images/why-flixie-alien.jpg'
              : null
        }
      ],
      'people': [
        for (final id in ['viewer', if (!solo) 'jamie'])
          {
            'id': id,
            'response': id == 'viewer' ? 'joined' : reply,
            'logged': false,
            'missed': false,
            'watchEntryId': null,
            'user': {
              'id': id,
              'username': id == 'viewer' ? 'Maya' : 'Jamie',
              'profileBadges': [id == 'viewer' ? 'OG_USER' : 'EARLY_ADOPTER'],
              if (images)
                'avatar': {
                  'id': id == 'viewer' ? 1 : 2,
                  'key': id,
                  'displayName': id,
                  'storagePath': 'fixture',
                  'imageUrl':
                      'http://127.0.0.1:8773/avatars/${id == 'viewer' ? 'cat' : 'astronaut'}.png'
                }
            }
          }
      ],
      'where': {'kind': 'cinema', 'hostId': null, 'venue': 'Example cinema'},
      'schedule': dateOnly || timed
          ? {
              'at': dateOnly ? '2099-11-14T12:00:00Z' : '2099-11-14T19:30:00Z',
              'dateOnly': dateOnly
            }
          : null,
      'proposal': null,
    };

class UnifiedPlanFixtureService extends UnifiedWatchPlanService {
  UnifiedPlanFixtureService({Map<String, dynamic>? initial})
      : json = initial ?? unifiedPlanJson();
  Map<String, dynamic> json;
  final creates = <Map<String, dynamic>>[],
      changes = <Map<String, dynamic>>[],
      logs = <Map<String, dynamic>>[];
  bool failSave = false;
  Object? logError;
  Completer<UnifiedWatchPlan>? pending;
  UnifiedWatchPlan get value => UnifiedWatchPlan.fromJson(json);
  @override
  Future<List<UnifiedWatchPlan>> plans() async => [value];
  @override
  Future<WatchPlanPage> historyPage({String? cursor}) async =>
      (plans: await plans(), nextCursor: null);
  @override
  Future<UnifiedWatchPlan> plan(String id) async {
    if (pending != null) return await pending!.future;
    return value;
  }

  @override
  Future<List<Friendship>> friends(String id) async => [
        for (final name in ['Jamie', 'Robin', 'Ellis'])
          Friendship(
              id: name.toLowerCase(),
              friend: FriendshipUser(
                  id: name.toLowerCase(),
                  username: name,
                  profileBadges: const ['EARLY_ADOPTER']),
              createdAt: '',
              updatedAt: '')
      ];
  @override
  Future<List<Group>> groups(String id) async => [
        const Group(
            id: 'club', name: 'Film Club', ownerId: 'viewer', memberCount: 4)
      ];
  @override
  Future<List<GroupMember>> members(String id) async => [
        for (final name in ['Maya', 'Jamie', 'Robin', 'Ellis'])
          GroupMember(
              groupId: id,
              memberId: name == 'Maya' ? 'viewer' : name.toLowerCase(),
              role: name == 'Maya' ? 'OWNER' : 'MEMBER',
              inviteStatus: 'ACCEPTED',
              username: name,
              profileBadges: const ['EARLY_ADOPTER'])
      ];
  @override
  Future<List<MovieShort>> searchMovies(String query) async =>
      [const MovieShort(id: 348, name: 'Alien')];
  @override
  Future<List<WatchProvider>> movieProviders(int id, String region) async => [];
  @override
  Future<List<WatchProvider>> userProviders(String id) async => [];
  @override
  Future<UnifiedWatchPlan> create(Map<String, dynamic> draft) async {
    creates.add(draft);
    if (failSave) throw StateError('Fixture save unavailable');
    return value;
  }

  @override
  Future<UnifiedWatchPlan> change(
      UnifiedWatchPlan plan, Map<String, dynamic> change) async {
    changes.add(change);
    if (change['action'] == 'join') {
      (json['people'] as List)[1]['response'] = 'joined';
    }
    if (change['action'] == 'decline') {
      (json['people'] as List)[1]['response'] = 'declined';
    }
    if (change['action'] == 'agree') {
      (json['proposal'] as Map)['approvals'] = ['viewer', 'jamie'];
    }
    if (change['action'] == 'confirm') {
      json['confirmed'] = true;
      json['proposal'] = null;
    }
    if (change['action'] == 'propose') {
      json['proposal'] = {
        'id': change['id'],
        'where': change['where'],
        'schedule': change['schedule'],
        'approvals': ['viewer']
      };
    }
    json['revision'] = (json['revision'] as int) + 1;
    return value;
  }

  @override
  Future<UnifiedWatchPlan> log(
      UnifiedWatchPlan plan, Map<String, dynamic> details) async {
    logs.add(details);
    if (logError != null) throw logError!;
    if (failSave) throw StateError('Fixture save unavailable');
    (json['people'] as List)[0]['logged'] = true;
    (json['people'] as List)[0]['rated'] = details['rating'] != null;
    (json['people'] as List)[0]['watchEntryId'] = 'fixture-viewer-watch';
    if ((json['where'] as Map)['kind'] != 'separately' &&
        json['firstWatch'] == null) {
      json['firstWatch'] = {
        'userId': 'viewer',
        'watchedAt': details['watchedAt']
      };
    }
    json['attendance'] = {
      'viewer': details['attendance'] ?? <String, String>{}
    };
    json['revision'] = (json['revision'] as int) + 1;
    return value;
  }
}
