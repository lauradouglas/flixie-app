import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

extension CloseFriendName on FriendshipUser {
  String get label =>
      firstName?.trim().isNotEmpty == true ? firstName!.trim() : username;
}

/// Private Watchlist attribution, kept separate from public title metadata.
class WatchlistCredit {
  const WatchlistCredit(this.sender, this.note);
  final FriendshipUser sender;
  final String? note;
  String get label => sender.label;
}

class WatchlistSuggestion {
  const WatchlistSuggestion(
      {required this.id,
      required this.sender,
      required this.isShow,
      required this.title,
      required this.accepted,
      this.isCloseFriend = true,
      required this.sentAt,
      this.note});
  final String id;
  final FriendshipUser sender;
  final bool isShow, accepted, isCloseFriend;
  final WatchlistMovieDetails title;
  final DateTime sentAt;
  final String? note;
  (bool, int) get key => (isShow, title.id);
  WatchlistCredit get credit => WatchlistCredit(sender, note);

  factory WatchlistSuggestion.fromJson(Map<String, dynamic> row) {
    final media = row['title'] as Map<String, dynamic>;
    final title = WatchlistMovieDetails.fromJson({
      ...media,
      'releaseDate': media['releaseDate'] ?? media['firstAirDate']
    });
    final sender =
        FriendshipUser.fromJson(row['sender'] as Map<String, dynamic>);
    if (!const {'movie', 'show'}.contains(row['type']) ||
        !const {'pending', 'accepted'}.contains(row['status']) ||
        sender.id.isEmpty ||
        title.id <= 0) {
      throw const FormatException('Invalid recommendation');
    }
    final message = (row['note'] as String?)?.trim();
    return WatchlistSuggestion(
        id: row['id'] as String,
        sender: sender,
        isShow: row['type'] == 'show',
        title: title,
        accepted: row['status'] == 'accepted',
        isCloseFriend: row['isCloseFriend'] != false,
        sentAt: DateTime.parse(row['createdAt'] as String),
        note: message == null || message.isEmpty ? null : message);
  }
}

typedef RecommendationDecision = ({
  bool alreadySaved,
  WatchlistMovie? movie,
  Map<String, dynamic>? show
});
