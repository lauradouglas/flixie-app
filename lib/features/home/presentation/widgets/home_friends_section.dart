import 'home_tablet_layout.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:flixie_app/core/safety/safety_service.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/features/profile/presentation/widgets/activity_tile.dart';
import 'package:flixie_app/features/recommendations/models/endorsement_changes.dart';
import 'package:flixie_app/features/social/data/friend_service.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import '../../domain/home_community_selection.dart';
import 'home_activity_story.dart';
import '../models/home_activity_presentation.dart';
import 'package:flixie_app/core/widgets/flixie_section_header.dart';

typedef HomeFriendLoader = Future<List<ActivityListItem>> Function(
    String userId);
Future<List<ActivityListItem>> _loadFriends(String userId) =>
    FriendService.getFriendsActivityLists(userId, days: 14, limit: 3);

/// Bounded friend activity with excerpts and the existing spoiler-aware full post.
class HomeFriendsSection extends StatefulWidget {
  const HomeFriendsSection(
      {super.key, required this.userId, this.load = _loadFriends});
  final String userId;
  final HomeFriendLoader load;
  @override
  State<HomeFriendsSection> createState() => HomeFriendsSectionState();
}

class HomeFriendsSectionState extends State<HomeFriendsSection> {
  List<ActivityListItem> _items = [];
  bool _failed = false;
  int _generation = 0;
  AuthProvider? _auth;
  int? _activityVersion;
  @override
  void initState() {
    super.initState();
    EndorsementChanges.instance.addListener(_friendshipsChanged);
    SafetyService.changes.addListener(_safetyChanged);
    refresh();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.read<AuthProvider?>();
    if (identical(auth, _auth)) return;
    _auth?.removeListener(_activityChanged);
    _auth = auth;
    _activityVersion = auth?.revisionFor(ActivityArea.social);
    auth?.addListener(_activityChanged);
  }

  void _activityChanged() {
    if (_auth?.dbUser?.id != widget.userId) {
      ++_generation;
      if (mounted && _items.isNotEmpty) setState(() => _items = []);
      return;
    }
    if (_activityVersion != _auth?.revisionFor(ActivityArea.social)) {
      _activityVersion = _auth?.revisionFor(ActivityArea.social);
      refresh();
    }
  }

  void _friendshipsChanged() {
    if (EndorsementChanges.instance.viewerId == widget.userId) refresh();
  }

  void _safetyChanged() {
    if (mounted) {
      setState(() => _items = _items
          .where((item) => !SafetyService.isBlocked(item.userId))
          .toList(growable: false));
    }
  }

  @override
  void didUpdateWidget(HomeFriendsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId || oldWidget.load != widget.load) {
      refresh();
    }
  }

  Future<void> refresh() async {
    final generation = ++_generation;
    final owner = widget.userId;
    setState(() {
      _items = [];
      _failed = false;
    });
    try {
      final items = await widget.load(owner);
      if (!mounted ||
          generation != _generation ||
          owner != widget.userId ||
          (_auth != null && _auth!.dbUser?.id != owner)) {
        return;
      }
      setState(() => _items = selectHomeCommunityItems(items.where((item) =>
              !item.removed &&
              item.userId != owner &&
              !SafetyService.isBlocked(item.userId)))
          .take(2)
          .toList(growable: false));
    } catch (_) {
      if (mounted && generation == _generation) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _auth?.removeListener(_activityChanged);
    EndorsementChanges.instance.removeListener(_friendshipsChanged);
    SafetyService.changes.removeListener(_safetyChanged);
    super.dispose();
  }

  Future<void> _open(ActivityListItem item) {
    if (HomeActivityPresentation(item).kind == HomeActivityKind.plan) {
      return context.push<void>('/plans');
    }
    final listPath = HomeActivityPresentation(item).listPath;
    if (listPath != null) {
      return context.push<void>(listPath);
    }
    final owner = widget.userId;
    final generation = _generation;
    return showFlixiePromptSheet<void>(
        context: context,
        maxHeightFraction: .9,
        builder: (sheetContext) => ListenableBuilder(
            listenable: Listenable.merge([
              if (_auth != null) _auth!,
              EndorsementChanges.instance,
              SafetyService.changes
            ]),
            builder: (context, child) => !mounted ||
                    generation != _generation ||
                    (_auth != null && _auth!.dbUser?.id != owner) ||
                    SafetyService.isBlocked(item.userId)
                ? TextButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('Return to Home'))
                : ActivityTile(
                    item: item,
                    embedded: true,
                    dismissSheetOnNavigate: true,
                    feedStyle: true,
                    detailSource: DetailSource.friendActivity)));
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty && !_failed) return const SizedBox.shrink();
    final wide = HomeTabletLayout.active(context);
    final stories = [
      for (final item in _items)
        HomeActivityStory(
            item: item,
            bottomSpacing: 0,
            onOpen: () => _open(item),
            onComments: () => _openConversation(item),
            onProfile: () => context.push('/friends/${item.userId}')),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FlixieSectionHeader(
          title: 'Friends’ activity',
          padding: EdgeInsets.fromLTRB(wide ? 0 : 20, 0, wide ? 0 : 12, 8),
          trailingLabel: 'See all',
          onTrailingTap: () => context.push('/friends-activity')),
      Padding(
          padding: EdgeInsets.fromLTRB(wide ? 0 : 20, 0, wide ? 0 : 20, 16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_failed) ...[
              const Text('Couldn’t load your friends’ activity.'),
              TextButton(onPressed: refresh, child: const Text('Try again'))
            ],
            if (wide && stories.length == 2)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: stories.first),
                const SizedBox(width: 26),
                Expanded(child: stories.last),
              ])
            else
              for (final story in stories) ...[
                if (story != stories.first)
                  Divider(
                      height: 16,
                      thickness: .5,
                      color:
                          context.colors.tabBarBorder.withValues(alpha: .55)),
                story,
              ],
          ])),
    ]);
  }

  Future<void> _openConversation(ActivityListItem item) async {
    if ((_auth != null && _auth!.dbUser?.id != widget.userId) ||
        SafetyService.isBlocked(item.userId)) {
      return;
    }
    await context.push<void>(
        '/friends/activity/${Uri.encodeComponent(item.userId)}/${item.type.value}/${Uri.encodeComponent(item.id)}');
  }
}
