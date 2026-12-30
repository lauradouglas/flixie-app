import 'profile_milestone_badges.dart';
import 'profile_cover.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import 'expandable_profile_bio.dart';
import 'package:flutter/material.dart';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/profile/presentation/widgets/edit_profile_sheet.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/models/profile_avatar.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_badges.dart';

class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.displayName,
    required this.username,
    this.memberSince,
    this.headerActions = const [],
    this.topInset = 0,
    this.userId,
    this.onPreview,
    this.onPeople,
    this.bio,
    this.iconColor,
    this.avatar,
    this.profileBadges = const [],
    this.cover,
    this.compact = false,
  });

  final List<Widget> headerActions;
  final double topInset;
  final String? userId;
  final String displayName;
  final String username;
  final String? memberSince;
  final VoidCallback? onPreview;
  final VoidCallback? onPeople;
  final String? bio;
  final Map<String, dynamic>? iconColor;
  final ProfileAvatar? avatar;
  final List<String> profileBadges;
  final String? cover;
  final bool compact;

  Color get _avatarColor {
    final hex = ((iconColor?['hexCode'] ?? iconColor?['hex']) as String? ?? '')
        .replaceAll('#', '');
    if (hex.isEmpty) return FlixieColors.primary;
    return Color(int.tryParse('0xFF$hex') ?? FlixieColors.primary.toARGB32());
  }

  void _openEditSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      enableDrag: false,
      isDismissible: false,
      backgroundColor: context.colors.tabBarBackgroundFocused,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => EditProfileSheet(
        currentUsername: username,
        currentBio: bio,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Padding(
          padding: EdgeInsets.fromLTRB(18, topInset + 8, 18, 8),
          child: Row(children: [
            ProfileAvatarView(
                avatar: avatar,
                fallbackText: displayName.isEmpty ? '?' : displayName[0],
                fallbackColor: _avatarColor,
                size: 40,
                profileBadges: profileBadges),
            const SizedBox(width: 12),
            Expanded(
                child: Text('My diary',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: context.colors.white))),
            ...headerActions
          ]));
    }
    return ProfileCover(
        image: cover,
        inset: topInset,
        top: Padding(
            padding: EdgeInsets.fromLTRB(18, topInset, 12, 0),
            child: Row(children: [
              const Flexible(
                  child: Align(
                      alignment: Alignment.centerLeft,
                      child: FlixieWordmark(fontSize: 30))),
              for (final action in headerActions.reversed)
                Material(
                    type: MaterialType.circle,
                    color: context.colors.background.withValues(alpha: .85),
                    child: action)
            ])),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Padding(
                padding: const EdgeInsets.all(6),
                child: ProfileAvatarView(
                    avatar: avatar,
                    fallbackText: displayName.isEmpty
                        ? '?'
                        : displayName[0].toUpperCase(),
                    fallbackColor: _avatarColor,
                    size: 78,
                    profileBadges: profileBadges)),
            const SizedBox(width: 16),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(displayName,
                      style: TextStyle(
                          color: context.colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('@$username',
                      style:
                          TextStyle(color: context.colors.light, fontSize: 14)),
                  const SizedBox(height: 8),
                ])),
          ]),
          if (profileBadges.isNotEmpty && userId == null) ...[
            const SizedBox(height: 4),
            ProfileBadgePills(badges: profileBadges, compact: true),
          ],
          if (userId != null) ...[
            const SizedBox(height: 4),
            ProfileMilestoneBadges(
                key: ValueKey(userId),
                userId: userId!,
                editable: true,
                identityBadges: profileBadges),
          ],
          if (bio?.isNotEmpty == true) ...[
            SizedBox(height: userId == null ? 12 : 4),
            ExpandableProfileBio(text: bio!),
          ],
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, box) {
            final stacked = box.maxWidth < 302 ||
                MediaQuery.textScalerOf(context).scale(14) > 16;
            final buttons = [
              FilledButton.icon(
                  onPressed: () => _openEditSheet(context),
                  style: FilledButton.styleFrom(
                      backgroundColor: FlixieColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 46),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12))),
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Edit profile')),
              if (onPreview != null)
                FilledButton.tonalIcon(
                    onPressed: onPreview,
                    style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: const Size(0, 46),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12))),
                    icon: const Icon(Icons.visibility_outlined, size: 17),
                    label: const Text('Preview')),
              if (onPeople != null)
                FilledButton.tonal(
                    onPressed: onPeople,
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12))),
                    child: const Text('Friends'))
            ];
            if (stacked) {
              return Wrap(spacing: 8, runSpacing: 8, children: buttons);
            }
            return Row(children: [
              for (int j = 0; j < buttons.length; j++) ...[
                if (j > 0) const SizedBox(width: 8),
                Expanded(
                    flex: j == 0
                        ? 14
                        : j == 1
                            ? 12
                            : 9,
                    child: buttons[j])
              ]
            ]);
          }),
          const SizedBox(height: 12)
        ]));
  }
}
