import 'package:flixie_app/models/friendship.dart';

/// Search by display name or username without reordering the source list.
List<T> selectFriends<T>(
  Iterable<T> source, {
  required FriendshipUser? Function(T) userOf,
  String query = '',
}) {
  final q = query.trim().toLowerCase();
  final matches = <T>[];
  for (final item in source) {
    final user = userOf(item);
    if (user == null) continue;
    final name = '${user.displayName} ${user.username} ${user.firstName ?? ''}'
        .toLowerCase();
    if (q.isNotEmpty && !name.contains(q)) continue;
    matches.add(item);
  }
  return matches;
}
