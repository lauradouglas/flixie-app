import 'package:flixie_app/models/profile_avatar.dart';

class FriendEndorsement {
  const FriendEndorsement(
      {required this.userId,
      required this.username,
      required this.action,
      this.rating,
      this.avatar,
      this.profileBadges = const []});
  final String userId, username, action;
  final int? rating;
  final ProfileAvatar? avatar;
  final List<String> profileBadges;

  String get text => switch (action) {
        'recommendation' => '$username recommends this',
        'favourite' => 'One of $username’s favourites',
        'rating' => '$username rated this $rating/10',
        _ => '',
      };

  static List<FriendEndorsement> parse(dynamic value) =>
      (value is List ? value : const [])
          .whereType<Map<String, dynamic>>()
          .where((e) =>
              e['userId'] is String &&
              e['username'] is String &&
              (e['username'] as String).trim().isNotEmpty &&
              (e['action'] == 'recommendation' ||
                  e['action'] == 'favourite' ||
                  (e['action'] == 'rating' &&
                      e['rating'] is int &&
                      e['rating'] >= 8 &&
                      e['rating'] <= 10)))
          .take(3)
          .map((e) => FriendEndorsement(
              userId: e['userId'],
              username: e['username'],
              action: e['action'],
              rating: e['rating'] as int?,
              avatar: e['avatar'] is Map<String, dynamic>
                  ? ProfileAvatar.fromJson(e['avatar'])
                  : null,
              profileBadges: (e['profileBadges'] as List? ?? [])
                  .whereType<String>()
                  .toList()))
          .toList();

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'username': username,
        'action': action,
        if (rating != null) 'rating': rating,
        'avatar': avatar?.toJson(),
        'profileBadges': profileBadges
      };
}
