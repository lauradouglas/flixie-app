import 'package:flixie_app/models/friendship.dart';

const closeFriendMatchingInfo =
    'Watchlist matching starts when you become Close Friends. You’ll see titles you both saved and when one of you has watched a title the other saved. Either of you can turn matching off in Saved for us.';

enum CloseFriendDecision {
  accept('accepted'),
  decline('declined'),
  cancel('cancelled');

  const CloseFriendDecision(this.status);
  final String status;
}

class CloseFriendRequest {
  const CloseFriendRequest(
      {required this.id, required this.person, required this.incoming});
  final String id;
  final FriendshipUser person;
  final bool incoming;

  factory CloseFriendRequest.fromJson(Map<String, dynamic> json) =>
      CloseFriendRequest(
          id: json['id'] as String,
          person: FriendshipUser.fromJson(json['user'] as Map<String, dynamic>),
          incoming: json['incoming'] as bool);
}

typedef CloseFriendsMembership = ({
  List<FriendshipUser> friends,
  List<FriendshipUser> legacy,
  List<CloseFriendRequest> requests,
});
