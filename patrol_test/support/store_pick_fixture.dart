import 'package:flixie_app/features/pick_for_us/pick_for_us_screen.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/group.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'store_screenshot_fixture.dart' show screenshotMovies, screenshotAvatar;

/// Deterministic capture data. Activity and availability are illustrative;
/// this service never reads or writes a real account or calls a live picker.
class StorePickService extends PickForUsService {
  StorePickService({this.region = 'GB'});
  final String region;
  @override
  Future<Map<int, String>> providerLogos() async => {};
  @override
  Future<List<WatchProvider>> providers(String id) async => [];
  @override
  Future<FriendsData> friends(String id) async => const FriendsData(
      friendships: [], pendingFriends: [], requestedFriends: []);
  @override
  Future<List<Group>> groups(String id) async => [];
  @override
  Future<PickForUsResponse> pick({
    String? friendId,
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
    required bool openToRent,
  }) async =>
      PickForUsResponse.fromJson({
        'choices': [
          {
            ...screenshotMovies.first,
            'genreNames': ['Science fiction', 'Drama'],
            'reasonDetails': [
              {'code': 'taste_genre', 'text': 'For your taste in sci-fi'},
              {'code': 'runtime', 'text': 'Fits your 3-hour evening'},
              {'code': 'watchlist', 'text': 'Already on your watchlist'},
            ],
            'friendEndorsements': [
              {
                'userId': 'store-pick-robin',
                'username': 'Robin',
                'action': 'recommendation',
                'profileBadges': ['EARLY_ADOPTER'],
            if (screenshotAvatar('astronaut') case final avatar?) 'avatar': avatar,
              }
            ],
            'availability': {
              'rule': 'any_participant',
              'viewers': [
                {
                  'userId': 'store-viewer',
                  'region': region,
                  'check': 'checked',
                  'offers': [
                    {
                      'providerId': 8,
                      'providerName': 'Netflix',
                      'type': 'subscription'
                    }
                  ],
                }
              ]
            },
          }
        ],
        'message': null,
        'search': {'outcome': 'matches'},
      });
}
