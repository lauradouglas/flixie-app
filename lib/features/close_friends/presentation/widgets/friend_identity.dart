import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/models/friendship.dart';
import '../../models/watchlist_suggestion.dart';

class FriendAvatar extends StatelessWidget {
  const FriendAvatar(this.person, {super.key, this.size = 44});
  final FriendshipUser person;
  final double size;
  @override
  Widget build(BuildContext context) => ProfileAvatarView(
      avatar: person.avatar,
      profileBadges: person.profileBadges,
      size: size,
      fallbackColor: FlixieColors.primary,
      fallbackText: person.label.isEmpty
          ? '?'
          : person.label.characters.first.toUpperCase());
}

class FriendIdentity extends StatelessWidget {
  const FriendIdentity(this.person,
      {super.key, required this.action, this.compactAction = false});
  final FriendshipUser person;
  final Widget action;
  final bool compactAction;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final stacked = !compactAction &&
            box.maxWidth < MediaQuery.textScalerOf(context).scale(230);
        return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              FriendAvatar(person),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(person.label,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    Text('@${person.username}',
                        style: TextStyle(
                            color: context.colors.light, fontSize: 13)),
                    if (stacked) action,
                  ])),
              if (!stacked) ...[const SizedBox(width: 6), action],
            ]));
      });
}
