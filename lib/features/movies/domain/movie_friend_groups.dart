import 'package:flixie_app/models/movie_friend_activity.dart';

enum FriendActivityTab {
  all,
  watched,
  ratings,
  recommend,
  watchlist,
  favourites,
  rewatched,
  reviews
}

typedef FriendScoreGroup = ({
  int? low,
  int? high,
  List<MovieFriendActivity> friends
});

/// One person per group. Recommendations and diary entries are independent of scores.
class MovieFriendGroups {
  MovieFriendGroups(Iterable<MovieFriendActivity> source,
      {required bool hideRatings}) {
    final seen = <String>{};
    friends =
        source.where((f) => f.userId.isNotEmpty && seen.add(f.userId)).toList();
    // The API's activity rank includes the score. Keep previews and searches
    // independent of that order while the viewer has ratings hidden.
    if (hideRatings) {
      friends.sort((a, b) =>
          a.username.toLowerCase().compareTo(b.username.toLowerCase()));
    }
    final scores = <int, List<MovieFriendActivity>>{};
    final unrated = <MovieFriendActivity>[];
    var total = 0;
    for (final f in friends) {
      final rating = f.rating;
      if (rating != null && rating >= 1 && rating <= 10) {
        rated.add(f);
        if (!hideRatings) {
          total += rating;
          (scores[rating] ??= []).add(f);
        }
      } else {
        unrated.add(f);
      }
    }
    if (scores.isEmpty) return;
    average = total / rated.length;
    if (scores.length <= 3) {
      for (final score in scores.keys.toList()
        ..sort((a, b) => b.compareTo(a))) {
        breakdown.add((low: score, high: score, friends: scores[score]!));
      }
    } else {
      for (final (low, high) in const [(9, 10), (7, 8), (1, 6)]) {
        final members = [for (var i = high; i >= low; i--) ...?scores[i]];
        if (members.isNotEmpty) {
          breakdown.add((low: low, high: high, friends: members));
        }
      }
    }
    if (unrated.isNotEmpty) {
      breakdown.add((low: null, high: null, friends: unrated));
    }
  }

  late final List<MovieFriendActivity> friends;
  final rated = <MovieFriendActivity>[];
  double? average;
  final breakdown = <FriendScoreGroup>[];
  late final tabs = {
    FriendActivityTab.all: friends,
    FriendActivityTab.watched: friends.where((f) => f.watched).toList(),
    FriendActivityTab.ratings: rated,
    FriendActivityTab.recommend:
        friends.where((f) => f.recommended == true).toList(),
    FriendActivityTab.watchlist: friends.where((f) => f.onWatchlist).toList(),
    FriendActivityTab.favourites: friends.where((f) => f.favorited).toList(),
    FriendActivityTab.rewatched:
        friends.where((f) => f.isRewatch || (f.watchCount ?? 0) > 1).toList(),
    FriendActivityTab.reviews: friends.where((f) => f.reviewed).toList(),
  };
}
