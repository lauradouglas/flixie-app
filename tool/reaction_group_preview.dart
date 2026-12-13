// Isolated marketing fixture: production picker, fictional people and offers.
// No authentication, real accounts, live recommendations or plan creation.
import 'dart:async';
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/pick_for_us/pick_for_us_screen.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/group.dart';
import 'package:flixie_app/models/group_member.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watch_provider.dart';

const reactionGroupId = 'reaction-fictional-group';
const reactionViewerId = 'reaction-fictional-you';
const reactionGroupName = 'You, Jamie & Sophie';
const reactionPosterUrl = 'https://fixtures.flixie.invalid/grand-budapest.jpg';

class ReactionGroupService extends PickForUsService {
  String? selectedGroup;
  int? selectedMinutes;
  bool? selectedRewatches;
  String? selectedMood;
  @override
  Future<Map<int, String>> providerLogos() async => {};
  @override
  Future<List<WatchProvider>> providers(String id) async => [];
  @override
  Future<FriendsData> friends(String id) async => const FriendsData(
      friendships: [], pendingFriends: [], requestedFriends: []);
  @override
  Future<List<Group>> groups(String id) async => const [
        Group(
            id: reactionGroupId,
            name: reactionGroupName,
            ownerId: reactionViewerId,
            memberCount: 3)
      ];
  @override
  Future<List<GroupMember>> groupMembers(String id) async => const [
        GroupMember(
            groupId: reactionGroupId,
            memberId: reactionViewerId,
            role: 'OWNER',
            username: 'You',
            inviteStatus: 'ACCEPTED',
            profileBadges: ['FOUNDER']),
        GroupMember(
            groupId: reactionGroupId,
            memberId: 'reaction-fictional-jamie',
            role: 'MEMBER',
            username: 'Jamie',
            inviteStatus: 'ACCEPTED',
            profileBadges: ['EARLY_ADOPTER']),
        GroupMember(
            groupId: reactionGroupId,
            memberId: 'reaction-fictional-sophie',
            role: 'MEMBER',
            username: 'Sophie',
            inviteStatus: 'ACCEPTED',
            profileBadges: ['EARLY_ADOPTER'])
      ];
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
  }) async {
    selectedGroup = groupId;
    selectedMinutes = maxMinutes;
    selectedRewatches = allowRewatches;
    selectedMood = mood;
    if (groupId != reactionGroupId ||
        maxMinutes != 120 ||
        allowRewatches ||
        mood != 'laugh') {
      throw StateError('The capture must select three people, two hours, '
          'Have a laugh and no rewatches.');
    }
    return const PickForUsResponse([
      PickForUsResult(
          MovieShort(
              id: 120467,
              name: 'The Grand Budapest Hotel',
              poster: reactionPosterUrl,
              releaseDate: '2014-02-26'),
          99,
          year: '2014',
          genres: ['Comedy', 'Adventure'],
          reasonCodes: ['runtime', 'experience', 'rewatch'],
          reasonDetails: [
            'Under your 2-hour limit',
            'A comedy for your Have a laugh mood',
            'New to all three of you',
          ],
          availabilityRule: 'common_provider',
          viewers: [
            PickViewerAvailability(reactionViewerId, 'GB', 'checked', [
              'Disney+'
            ], providerOffers: [
              PickProviderOption(337, 'Disney+', 'subscription')
            ]),
            PickViewerAvailability(
                'reaction-fictional-jamie', 'GB', 'checked', [
              'Disney+'
            ], providerOffers: [
              PickProviderOption(337, 'Disney+', 'subscription')
            ]),
            PickViewerAvailability(
                'reaction-fictional-sophie', 'GB', 'checked', [
              'Disney+'
            ], providerOffers: [
              PickProviderOption(337, 'Disney+', 'subscription')
            ]),
          ]),
    ], null, outcome: 'matches');
  }
}

Future<void> prepareReactionGroupArtwork() async {
  final bytes =
      await rootBundle.load('assets/images/welcome/grand-budapest-hotel.jpg');
  final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
  final image = ImageInfo(image: (await codec.getNextFrame()).image);
  PaintingBinding.instance.imageCache.putIfAbsent(
      const CachedNetworkImageProvider(reactionPosterUrl),
      () => OneFrameImageStreamCompleter(Future.value(image)));
}

void _walk(Element element, void Function(Element) visit) {
  if (element.widget case Offstage(offstage: true)) return;
  visit(element);
  element.visitChildren((child) => _walk(child, visit));
}

Future<Element> _text(String label) async {
  final deadline = DateTime.now().add(const Duration(seconds: 30));
  while (DateTime.now().isBefore(deadline)) {
    Element? result;
    final root = WidgetsBinding.instance.rootElement;
    if (root != null) {
      _walk(root, (element) {
        if (element.widget case Text(:final data, :final textSpan)) {
          if ((data ?? textSpan?.toPlainText()) == label) result ??= element;
        }
      });
    }
    if (result != null) return result!;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  throw StateError('Capture did not find $label');
}

Future<void> _press(String label) async {
  final target = await _text(label);
  await Scrollable.ensureVisible(target,
      duration: const Duration(milliseconds: 150), alignment: .5);
  VoidCallback? action;
  target.visitAncestorElements((element) {
    action = switch (element.widget) {
      ButtonStyleButton(:final onPressed) => onPressed,
      InkResponse(:final onTap) => onTap,
      GestureDetector(:final onTap) => onTap,
      _ => null,
    };
    return action == null;
  });
  if (action == null) throw StateError('Capture action is disabled: $label');
  action!();
  await Future<void>.delayed(const Duration(milliseconds: 200));
  await WidgetsBinding.instance.endOfFrame;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // This replaces preferences only in this isolated preview process.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  await prepareReactionGroupArtwork();
  final errors = <String>[];
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    errors.add(details.exceptionAsString());
    previous?.call(details);
  };
  final service = ReactionGroupService();
  runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: PickForUsScreen(userId: reactionViewerId, service: service)));
  await _press('Have a laugh');
  await _press('Continue');
  await _press('Group');
  await _press(reactionGroupName);
  await _press('2 hours');
  await _press('Find our film');
  await _text('Your pick together');
  await _text('New to all three of you');
  await Future<void>.delayed(const Duration(milliseconds: 650));
  if (errors.isNotEmpty) throw StateError(errors.join('\n'));
  debugPrint('REACTION_GROUP_CAPTURE_READY: 3 viewers, 120-minute limit, '
      'laugh mood, no rewatches, 99-minute film; isolated fictional offers.');
}
