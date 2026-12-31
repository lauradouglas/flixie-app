import 'package:flixie_app/l10n/localization.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'profile_milestone_badges.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/close_friends_sheet.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/invite_friends_sheet.dart';
import 'package:flixie_app/features/close_friends/presentation/controllers/close_friends_controller.dart';
import 'package:flixie_app/models/friendship.dart' show FriendshipUser;
import 'package:provider/provider.dart';
import '../widgets/expandable_profile_bio.dart';
import 'package:flixie_app/features/social/data/community_service.dart';
import 'package:flixie_app/features/social/presentation/widgets/community_follow_button.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';

import '../controllers/friend_profile_controller.dart';
import '../friend_profile_action_flow.dart';

class FriendProfileHeader extends StatelessWidget {
  const FriendProfileHeader({super.key, required this.controller});
  final FriendProfileController controller;
  @override
  Widget build(BuildContext context) =>
      _modernHeader(context, controller.user!);
  Color get _avatarColor {
    final hex = controller.user?.iconColor?['hexCode'] as String?;
    if (hex != null) {
      try {
        return Color(int.parse(hex.replaceFirst('#', 'FF'), radix: 16));
      } catch (_) {}
    }
    return FlixieColors.primary;
  }

  String get _memberSinceLabel {
    final joined = DateTime.tryParse(controller.user?.createdAt ?? '');
    if (joined == null) return 'Member';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return 'Member since ${months[joined.month - 1]} ${joined.year}';
  }

  Widget _modernHeader(BuildContext context, User user) {
    final showFirstName =
        controller.friendshipStatus == FriendshipStatus.friends &&
            user.firstName?.trim().isNotEmpty == true;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Padding(
            padding: const EdgeInsets.all(6),
            child: ProfileAvatarView(
                avatar: user.avatar,
                fallbackText: (showFirstName ? user.initials : null) ??
                    (user.username.isEmpty ? '?' : user.username[0]),
                fallbackColor: _avatarColor,
                size: 76,
                profileBadges: user.profileBadges)),
        const SizedBox(width: 16),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(showFirstName ? user.firstName! : user.username,
              style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: context.colors.white)),
          if (controller.detailsVisible && user.creatorProfile != null)
            Text('✓ Verified ${user.creatorProfile!.role}',
                style:
                    TextStyle(color: context.colors.primaryText, fontSize: 13)),
          const SizedBox(height: 4),
          Text('@${user.username}',
              style: TextStyle(fontSize: 14, color: context.colors.medium)),
        ])),
      ]),
      const SizedBox(height: 12),
      if (controller.friendshipStatus == FriendshipStatus.friends)
        ProfileMilestoneBadges(
          key: ValueKey(user.id),
          userId: user.id,
          identityBadges: user.profileBadges,
        ),
      if (controller.detailsVisible && user.bio?.trim().isNotEmpty == true) ...[
        const SizedBox(height: 6),
        ExpandableProfileBio(text: user.bio!),
        const SizedBox(height: 8),
      ],
      Text(_memberSinceLabel,
          style: TextStyle(color: context.colors.medium, fontSize: 12)),
    ]);
  }
}

class FriendProfileActions extends StatelessWidget {
  const FriendProfileActions(
      {super.key,
      required this.controller,
      required this.flow,
      this.showCommunityFollow = false});
  final FriendProfileController controller;
  final FriendProfileActionFlow flow;
  final bool showCommunityFollow;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _profileActions(context),
        if (controller.friendshipStatus == FriendshipStatus.friends &&
            controller.user != null &&
            !controller.friendshipStatusLoading &&
            !controller.actionLoading)
          ProfileCloseFriendInvite(_person,
              onReview: () => showCloseFriendInvites(context,
                  personId: controller.subjectId)),
      ]);

  FriendshipUser get _person {
    final user = controller.user!;
    return FriendshipUser(
        id: user.id,
        username: user.username,
        firstName: user.firstName,
        avatar: user.avatar,
        profileBadges: user.profileBadges);
  }

  Widget _buildFriendshipButton(BuildContext context) {
    if (controller.actionLoading) {
      return const SizedBox(
        height: 48,
        child: Center(
          child: SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    switch (controller.friendshipStatus) {
      case FriendshipStatus.none:
        return ElevatedButton.icon(
          icon: const Icon(Icons.person_add_outlined),
          label: const Text('Add Friend'),
          style: ElevatedButton.styleFrom(
            backgroundColor: FlixieColors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: flow.sendFriendRequest,
        );

      case FriendshipStatus.requested:
        return OutlinedButton.icon(
          icon: const Icon(Icons.schedule_outlined),
          label: const Text('Request Pending'),
          style: OutlinedButton.styleFrom(
            foregroundColor: context.colors.warning,
            side: BorderSide(color: context.colors.warning),
          ),
          onPressed: null,
        );

      case FriendshipStatus.pending:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton.icon(
              icon: const Icon(Icons.check),
              label: const Text('Accept'),
              style: ElevatedButton.styleFrom(
                backgroundColor: context.colors.success,
                foregroundColor: Colors.black,
              ),
              onPressed: flow.acceptRequest,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: context.colors.danger,
                side: BorderSide(color: context.colors.danger),
              ),
              onPressed: flow.declineRequest,
              icon: const Icon(Icons.close_rounded),
              label: const Text('Decline'),
            ),
          ],
        );

      case FriendshipStatus.friends:
        return OutlinedButton.icon(
          icon: const Icon(Icons.person_remove_outlined),
          label: const Text('Remove Friend'),
          style: OutlinedButton.styleFrom(
            foregroundColor: context.colors.danger,
            side: BorderSide(color: context.colors.danger),
          ),
          onPressed: flow.removeFriend,
        );
    }
  }

  Future<void> _showFriendActions(BuildContext context) async {
    final action = await showFlixiePromptSheet<String>(
      context: context,
      builder: (sheet) =>
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Friends',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        CloseFriendsEntry(person: _person),
        CommunityFollowButton(
            path: 'profiles/${controller.subjectId}',
            service: const CommunityService()),
        ListTile(
            contentPadding: EdgeInsets.zero,
            leading:
                Icon(Icons.movie_outlined, color: context.colors.primaryText),
            title: const Text('Plan a watch'),
            onTap: () => Navigator.pop(sheet, 'plan')),
        ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.person_remove_outlined,
                color: context.colors.danger),
            title: const Text('Remove friend'),
            onTap: () => Navigator.pop(sheet, 'remove')),
      ]),
    );
    if (!context.mounted) return;
    if (action == 'plan') await flow.inviteToWatch();
    if (action == 'remove') await flow.removeFriend();
  }

  Widget _profileActions(BuildContext context) {
    if (controller.actionLoading) {
      return Container(
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.colors.surface.withValues(alpha: .55),
          borderRadius: BorderRadius.circular(24),
        ),
        child: const SizedBox(
          height: 20,
          width: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    if (controller.friendshipStatusLoading) {
      return Container(
        height: 50,
        decoration: BoxDecoration(
          color: context.colors.surface.withValues(alpha: .55),
          borderRadius: BorderRadius.circular(24),
        ),
      );
    }
    if (controller.friendshipStatus != FriendshipStatus.friends) {
      final friendship = _buildFriendshipButton(context);
      if (!showCommunityFollow) return friendship;
      return Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            friendship,
            CommunityFollowButton(
                path: 'profiles/${controller.subjectId}',
                service: const CommunityService()),
          ]);
    }
    return LayoutBuilder(builder: (context, constraints) {
      final style = FilledButton.styleFrom(
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      );
      final message = FilledButton.icon(
        onPressed: () => context.push('/chat/${controller.subjectId}'),
        icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
        label: const Text('Message'),
        style: style.copyWith(
            backgroundColor: WidgetStatePropertyAll(context.colors.primary),
            foregroundColor: const WidgetStatePropertyAll(Colors.white)),
      );
      final close = context
              .watch<CloseFriendsController?>()
              ?.contains(controller.subjectId) ==
          true;
      final friends = FilledButton.tonalIcon(
        onPressed: () => _showFriendActions(context),
        icon: Icon(close ? Icons.favorite_rounded : Icons.check_rounded,
            size: 18, color: context.colors.success),
        label: Text(close ? 'Close friends' : 'Friends'),
        style: style.copyWith(
            backgroundColor: WidgetStatePropertyAll(context.colors.surface),
            foregroundColor:
                WidgetStatePropertyAll(context.colors.textPrimary)),
      );
      if (constraints.maxWidth < 330 ||
          MediaQuery.textScalerOf(context).scale(14) > 19) {
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [friends, const SizedBox(height: 8), message]);
      }
      return Row(children: [
        Expanded(child: message),
        const SizedBox(width: 8),
        Expanded(child: friends),
        IconButton(
            onPressed: flow.inviteToWatch,
            tooltip: 'Watch Plan',
            icon: const Icon(Icons.event_outlined))
      ]);
    });
  }
}

class FriendProfileTotals extends StatelessWidget {
  const FriendProfileTotals(
      {super.key, required this.user, this.tablet = false});
  final User user;
  final bool tablet;
  @override
  Widget build(BuildContext context) => _modernStats(
      context,
      (user.watchedMovies?.length ?? 0) + (user.watchedShows?.length ?? 0),
      (user.movieWatchlist?.length ?? 0) + (user.showWatchlist?.length ?? 0),
      (user.favoriteMovies?.length ?? 0) + (user.favoriteShows?.length ?? 0));
  Widget _modernStats(
      BuildContext context, int watched, int watchlist, int favourites) {
    final user = this.user;
    final breakdowns = [
      '${user.watchedMovies?.length ?? 0} films · ${user.watchedShows?.length ?? 0} shows',
      '${user.movieWatchlist?.length ?? 0} films · ${user.showWatchlist?.length ?? 0} shows',
      '${user.favoriteMovies?.length ?? 0} films · ${user.favoriteShows?.length ?? 0} shows',
    ];
    final values = [
      (watched, 'Watched', Icons.visibility_outlined),
      (watchlist, 'Watchlist', Icons.bookmark_border_rounded),
      (favourites, context.l10n.favourites, Icons.favorite_border_rounded),
    ];
    if (tablet) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var i = 0; i < values.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text(values[i].$2,
                        style: TextStyle(
                            color: context.colors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600))),
                Text('${values[i].$1}',
                    style: TextStyle(
                        color: context.colors.primaryText,
                        fontSize: 24,
                        fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 4),
              Text(breakdowns[i],
                  style: TextStyle(
                      color: context.colors.medium, fontSize: 14, height: 1.4)),
            ]),
          ),
      ]);
    }
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          for (var i = 0; i < values.length; i++) ...[
            Expanded(
                child: Column(children: [
              Text('${values[i].$1}',
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: context.colors.white)),
              Text(values[i].$2,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.colors.medium, fontSize: 13)),
              const SizedBox(height: 5),
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(breakdowns[i],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 11,
                          height: 1.4,
                          color: context.colors.light))),
            ])),
            if (i < values.length - 1)
              Container(
                  width: 1, height: 36, color: context.colors.tabBarBorder),
          ],
        ]));
  }
}

class FriendProfileTabs extends StatelessWidget {
  const FriendProfileTabs({super.key, required this.controller});
  final FriendProfileController controller;
  @override
  Widget build(BuildContext context) => _profileTabs(context);
  Widget _profileTabs(BuildContext context) {
    const labels = ['Overview', 'Activity', 'Reviews'];
    return Row(children: [
      for (final i in [
        0,
        if (controller.friendshipStatus == FriendshipStatus.friends) 1,
        if (controller.friendshipStatus == FriendshipStatus.friends ||
            controller.user?.communitySharing == true)
          2
      ])
        Expanded(
          child: InkWell(
            onTap: () => controller.change(() => controller.selectedTab = i),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(labels[i],
                    style: TextStyle(
                      color: controller.selectedTab == i
                          ? context.colors.primaryText
                          : context.colors.light,
                      fontWeight: FontWeight.w700,
                    )),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 3,
                margin: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: controller.selectedTab == i
                      ? context.colors.primaryText
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ]),
          ),
        ),
    ]);
  }
}
