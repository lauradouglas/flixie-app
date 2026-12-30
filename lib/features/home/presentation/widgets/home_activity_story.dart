import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'package:flixie_app/features/profile/presentation/widgets/activity_tile.dart';
import 'home_community_preview.dart';

/// Story presentation with the existing shared reaction loading/mutation owner.
class HomeActivityStory extends StatelessWidget {
  const HomeActivityStory(
      {super.key,
      required this.item,
      required this.onOpen,
      required this.onProfile,
      this.onComments,
      this.community = false,
      this.bottomSpacing = 14});
  final ActivityListItem item;
  final VoidCallback onOpen, onProfile;
  final VoidCallback? onComments;
  final bool community;
  final double bottomSpacing;

  @override
  Widget build(BuildContext context) {
    final actor = context.watch<AuthProvider?>()?.dbUser?.id;
    return ActivityTile(
        key: ValueKey(
            'home-story:$actor:${item.userId}:${item.type.value}:${item.id}'),
        item: item,
        community: community,
        contentBuilder: (context, controls, comments) => HomeCommunityPreview(
            item: item,
            onOpen: onOpen,
            onProfile: onProfile,
            onComments: onComments,
            bottomSpacing: bottomSpacing,
            compact: !community,
            reactionControls: controls,
            commentCount: comments));
  }
}
