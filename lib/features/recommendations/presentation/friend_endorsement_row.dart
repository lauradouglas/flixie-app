import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import '../models/friend_endorsement.dart';

class FriendEndorsementRow extends StatelessWidget {
  const FriendEndorsementRow(
      {super.key,
      required this.evidence,
      required this.movieId,
      this.isShow = false});
  final FriendEndorsement evidence;
  final int movieId;
  final bool isShow;
  @override
  Widget build(BuildContext context) {
    if (evidence.action == 'rating' &&
        hideMovieRatings(context, movieId, isShow: isShow)) {
      return const SizedBox.shrink();
    }
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ProfileAvatarView(
              avatar: evidence.avatar,
              fallbackText: evidence.username,
              fallbackColor: FlixieColors.primary,
              size: 32,
              profileBadges: evidence.profileBadges),
          const SizedBox(width: 10),
          Expanded(
              child: Text(evidence.text,
                  style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: context.colors.textPrimary))),
        ]));
  }
}
