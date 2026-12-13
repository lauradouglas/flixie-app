import 'package:flixie_app/models/friend_media_interaction.dart';

/// One person per row, retaining both signals and that person's badge border.
List<FriendMediaInteraction> selectHomeFriendActivity(
    Iterable<FriendMediaInteraction> interactions) {
  final people = <String, FriendMediaInteraction>{};
  for (final item in interactions) {
    if (item.userId.isEmpty || (!item.onWatchlist && !item.favourited)) {
      continue;
    }
    final previous = people[item.userId];
    people[item.userId] = previous == null
        ? item
        : FriendMediaInteraction(
            userId: item.userId,
            username: item.username.isEmpty ? previous.username : item.username,
            avatar: item.avatar ?? previous.avatar,
            profileBadges: item.profileBadges.isEmpty
                ? previous.profileBadges
                : item.profileBadges,
            onWatchlist: previous.onWatchlist || item.onWatchlist,
            favourited: previous.favourited || item.favourited);
  }
  return List.unmodifiable(people.values);
}
