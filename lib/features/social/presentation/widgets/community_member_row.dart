import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/models/friendship.dart';
import '../../data/community_service.dart';
import 'community_follow_button.dart';
import 'community_media.dart';

class CommunityMemberRow extends StatelessWidget {
  const CommunityMemberRow(
      {super.key, required this.row, required this.divider});
  final Map<String, dynamic> row;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final user = FriendshipUser.fromJson(row);
    final mine =
        context.select<AuthProvider, String?>((auth) => auth.dbUser?.id) ==
            user.id;
    final name = user.firstName?.trim().isNotEmpty == true
        ? user.firstName!
        : user.username;
    final preview = row['recentReview'] as Map?;
    final profile = InkWell(
        onTap: () =>
            context.push('/community/profiles/${Uri.encodeComponent(user.id)}'),
        borderRadius: BorderRadius.circular(10),
        child: Row(children: [
          Padding(
              padding: const EdgeInsets.all(4),
              child: ProfileAvatarView(
                  avatar: user.avatar,
                  profileBadges: user.profileBadges,
                  contentSize: 40,
                  fallbackText: user.username.isEmpty ? '?' : user.username[0],
                  fallbackColor: context.colors.primary)),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(name,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                if (preview != null &&
                    preview['title'] != null &&
                    preview['reviewId'] != null)
                  Semantics(
                      button: true,
                      child: InkWell(
                          onTap: () => context.push(communityReviewPath(
                              user.id,
                              '${preview['kind']}-review',
                              preview['reviewId'])),
                          child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: Row(children: [
                                if (preview['posterPath'] != null) ...[
                                  CommunityPoster(
                                      path: preview['posterPath'], width: 26),
                                  const SizedBox(width: 8)
                                ],
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                      Text('Reviewed',
                                          style: TextStyle(
                                              color: context.colors.light,
                                              fontSize: 12,
                                              height: 1.35)),
                                      Text(preview['title'],
                                          style: const TextStyle(
                                              fontSize: 14,
                                              height: 1.35,
                                              fontWeight: FontWeight.w600)),
                                    ])),
                              ]))))
                else
                  Text('View profile & reviews',
                      style: TextStyle(
                          color: context.colors.light,
                          fontSize: 13,
                          height: 1.5)),
              ])),
        ]));
    final follow = CommunityFollowButton(
        key: ObjectKey(row),
        initialFollowing: row['isFollowing'] as bool?,
        onChanged: (value) => row['isFollowing'] = value,
        outlined: true,
        path: 'profiles/${user.id}',
        service: const CommunityService());
    return Column(children: [
      Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: LayoutBuilder(builder: (context, box) {
            if (mine) return profile;
            if (box.maxWidth < 280 ||
                MediaQuery.textScalerOf(context).scale(14) > 18) {
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    profile,
                    const SizedBox(height: 6),
                    Align(alignment: Alignment.centerRight, child: follow)
                  ]);
            }
            return Row(children: [
              Expanded(child: profile),
              const SizedBox(width: 10),
              ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * .39),
                  child: follow)
            ]);
          })),
      if (divider)
        Divider(color: context.colors.tabBarBorder, thickness: .5, height: 1)
    ]);
  }
}
