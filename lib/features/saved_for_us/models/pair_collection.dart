import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/friendship.dart';

enum PairGroup {
  agreed('Saved for us'),
  both('Both saved'),
  one('One of us has seen it'),
  together('Watched together');

  const PairGroup(this.label);
  final String label;
}

class PairFriend {
  const PairFriend(this.user, this.incoming, this.outgoing);
  final FriendshipUser user;
  final int incoming, outgoing;
  factory PairFriend.fromJson(Map<String, dynamic> row) => PairFriend(
      FriendshipUser.fromJson(row['user'] as Map<String, dynamic>),
      row['incoming'] as int,
      row['outgoing'] as int);
}

class PairTitle {
  const PairTitle(this.media,
      {this.group,
      this.agreed = false,
      this.planId,
      this.requestId,
      this.mine = false,
      this.note,
      this.watchedBy,
      this.watchedOn});
  final MovieShort media;
  final String? planId;
  String get planAction => planId != null
      ? 'View Watch Plan'
      : group == PairGroup.together
          ? 'Plan a rewatch'
          : 'Start a Watch Plan';
  final PairGroup? group;
  final String? requestId, note, watchedBy;
  final bool mine, agreed;
  final DateTime? watchedOn;

  factory PairTitle.fromJson(Map<String, dynamic> row, {PairGroup? group}) {
    final title = row['title'] as Map<String, dynamic>;
    if (!const {'movie', 'show'}.contains(title['type']) ||
        (title['id'] as int) <= 0) {
      throw const FormatException('Invalid title');
    }
    final note = (row['note'] as String?)?.trim();
    return PairTitle(
        MovieShort(
            id: title['id'] as int,
            name: title['title'] as String,
            poster: title['posterPath'] as String?,
            mediaType: title['type'] as String,
            releaseDate: title['releaseDate'] as String?),
        group: group ??
            (row['category'] == null
                ? null
                : PairGroup.values.byName(row['category'] as String)),
        requestId: row['id'] as String?,
        agreed: row['agreed'] == true || row['category'] == 'agreed',
        planId: row['planId'] as String?,
        mine: row['mine'] == true,
        note: note == null || note.isEmpty ? null : note,
        watchedBy: row['watchedBy'] as String?,
        watchedOn: DateTime.tryParse(row['watchedOn'] as String? ?? ''));
  }
}

class PairCollection {
  PairCollection.fromJson(Map<String, dynamic> row)
      : friendId = row['friendId'] as String,
        sharing = row['sharing'] as bool,
        matches = row['matches'] as bool,
        pending = [
          for (final item in row['pending'] as List)
            PairTitle.fromJson(item as Map<String, dynamic>)
        ],
        items = [
          for (final item in row['items'] as List)
            PairTitle.fromJson(item as Map<String, dynamic>),
          for (final item in row['together'] as List)
            PairTitle.fromJson(item as Map<String, dynamic>,
                group: PairGroup.together)
        ];
  final String friendId;
  final bool sharing, matches;
  final List<PairTitle> pending, items;
  List<PairTitle> inGroup(PairGroup group) =>
      items.where((i) => i.group == group).toList();
  bool waiting(MovieShort media) =>
      pending.any((p) => p.media.homeKey == media.homeKey);
  PairTitle? saved(MovieShort media) => items
      .where((item) =>
          item.media.homeKey == media.homeKey &&
          (item.agreed || item.group == PairGroup.together))
      .firstOrNull;
}
