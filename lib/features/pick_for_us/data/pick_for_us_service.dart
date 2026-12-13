import 'package:flixie_app/features/settings/data/reference_data_service.dart';
import 'package:flixie_app/models/group_member.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/group.dart';
import 'package:flixie_app/features/social/data/friend_service.dart';
import 'package:flixie_app/features/social/data/group_service.dart';
import '../models/pick_for_us_result.dart';

class PickForUsService {
  Future<Map<int, String>> providerLogos() async => {
        for (final provider in await ReferenceDataService.getWatchProviders())
          if (provider.logoPath.isNotEmpty) provider.id: provider.logoPath,
      };
  Future<List<GroupMember>> groupMembers(String id) =>
      GroupService.getGroupMembers(id);
  Future<List<WatchProvider>> providers(String id) =>
      UserService.getUserWatchProviders(id);
  Future<FriendsData> friends(String id) => FriendService.getFriends(id);
  Future<List<Group>> groups(String id) => GroupService.getUserGroups(id);
  Future<PickForUsResponse> pick(
      {String? friendId,
      String? groupId,
      String request = '',
      bool allowRewatches = false,
      Set<String> avoid = const {},
      Set<int> excludeMovieIds = const {},
      List<int> genreIds = const [],
      String genreMatch = 'all',
      String? originalLanguage,
      List<String> originalLanguages = const [],
      bool includePossible = true,
      bool includeUnknownContent = false,
      required int? maxMinutes,
      required String mood,
      required String venue,
      required String watching,
      required bool openToRent}) async {
    final revision = ApiClient.tokenRevision;
    final data = await ApiClient.post('/recommendations/pick-for-us',
        timeout: const Duration(seconds: 60),
        body: {
          if (friendId != null) 'friendId': friendId,
          if (groupId != null) 'groupId': groupId,
          'maxMinutes': maxMinutes,
          'mood': mood,
          'request': request,
          'allowRewatches': allowRewatches,
          'avoid': avoid.toList(),
          if (excludeMovieIds.isNotEmpty)
            'excludeMovieIds': excludeMovieIds.toList(),
          'genreIds': genreIds,
          'genreMatch': genreMatch,
          if (originalLanguages.isNotEmpty)
            'originalLanguages': originalLanguages
          else if (originalLanguage != null)
            'originalLanguage': originalLanguage,
          'includePossible': includePossible,
          'includeUnknownContent': includeUnknownContent,
          'venue': venue,
          'watching': watching,
          'openToRent': openToRent,
        }) as Map<String, dynamic>;
    if (revision != ApiClient.tokenRevision) {
      throw StateError('Pick viewer changed');
    }
    return PickForUsResponse.fromJson(data);
  }
}
