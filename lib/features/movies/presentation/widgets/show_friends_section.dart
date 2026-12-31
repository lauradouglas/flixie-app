import 'package:flutter/material.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/models/movie_friend_activity.dart';
import 'movie_friends_section.dart';

/// Show data adapts into the same opinion rows and searchable sheet as films.
class ShowFriendsSection extends StatelessWidget {
  const ShowFriendsSection(
      {super.key,
      required this.summary,
      this.showId = 0,
      this.showHeading = true});
  final TvShowFriendSummary? summary;
  final int showId;
  final bool showHeading;
  @override
  Widget build(BuildContext context) {
    final data = summary;
    if (data == null) return const SizedBox.shrink();
    if (data.friends.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showHeading) const FriendsHeading(),
          const SizedBox(height: 8),
          const Text(
              'When friends start this show, you’ll see their progress here.'),
        ],
      );
    }
    return MovieFriendsSection(
      movieId: showId,
      showHeading: showHeading,
      isShow: true,
      signedIn: true,
      loading: false,
      summaryLoaded: true,
      hasSummary: true,
      hasError: false,
      onReload: () {},
      activities: data.friends
          .map((friend) => MovieFriendActivity(
                userId: friend.userId,
                username: friend.username,
                avatar: friend.avatar,
                profileBadges: friend.profileBadges,
                watched: friend.watched,
                episodeProgress: friend.episodeProgress,
                onWatchlist: friend.onWatchlist,
                favorited: friend.favorited,
                reviewed: friend.reviewed,
                rating: friend.rating?.round(),
                recommended: friend.recommends ? true : null,
              ))
          .toList(),
    );
  }
}
