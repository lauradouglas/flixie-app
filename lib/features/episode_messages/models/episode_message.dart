import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/show.dart';

class EpisodeTarget {
  const EpisodeTarget(
      {required this.showId,
      required this.title,
      this.poster,
      required this.id,
      required this.season,
      required this.number});
  final String title;
  final String? poster;
  final int showId, id, season, number;
  String get code => 'S$season E$number';
  String get label => 'Season $season · Episode $number';
  factory EpisodeTarget.fromShow(TvShow show, TvEpisode e) => EpisodeTarget(
      showId: show.id,
      title: show.name,
      poster: show.posterPath,
      id: e.id,
      season: e.seasonNumber,
      number: e.episodeNumber);
  Map<String, dynamic> get coordinates =>
      {'episodeId': id, 'showId': showId, 'season': season, 'episode': number};
}

/// Previews deliberately have no field for a message, episode name, synopsis or still.
class EpisodeEnvelope {
  EpisodeEnvelope.fromJson(Map<String, dynamic> json)
      : id = json['id'] as String,
        friend =
            FriendshipUser.fromJson(json['friend'] as Map<String, dynamic>),
        target = EpisodeTarget(
            showId: json['showId'] as int,
            title: json['title'] as String,
            poster: json['posterPath'] as String?,
            id: json['episodeId'] as int,
            season: json['season'] as int,
            number: json['episode'] as int),
        watched = json['watched'] == true,
        watchedAt =
            DateTime.tryParse(json['watchedAt'] as String? ?? '')?.toLocal(),
        lastWatch = json['lastWatch'] == null
            ? null
            : (
                season: json['lastWatch']['seasonNumber'] as int,
                number: json['lastWatch']['episodeNumber'] as int
              ),
        revision = json['revision'] as String?,
        mine = json['mine'] == true,
        replied = json['replied'] == true,
        unread = json['unread'] == true,
        time = DateTime.parse(json['updatedAt'] as String).toLocal(),
        earlier = [
          for (final e in json['earlier'] as List? ?? []) e['id'] as int
        ];
  final String id;
  final String? revision;
  final FriendshipUser friend;
  final EpisodeTarget target;
  final bool watched, mine, unread, replied;
  final DateTime time;
  final DateTime? watchedAt;
  final ({int season, int number})? lastWatch;
  final List<int> earlier;

  String progressLabel(DateTime now) {
    if (watched) {
      final date = watchedAt;
      if (date != null) {
        final day = DateTime(date.year, date.month, date.day);
        if (day == DateTime(now.year, now.month, now.day)) {
          return 'Watched today';
        }
        if (day == DateTime(now.year, now.month, now.day - 1)) {
          return 'Watched yesterday';
        }
      }
      return 'Watched';
    }
    final last = lastWatch;
    if (last == null) return 'You haven’t started this show';
    if (earlier.isEmpty &&
        last.season == target.season &&
        last.number + 1 == target.number) {
      return 'Up next for you';
    }
    return 'Last watched · S${last.season} E${last.number}';
  }
}

class EpisodeLine {
  EpisodeLine.fromJson(Map<String, dynamic> json)
      : id = json['id'] as String,
        text = json['text'] as String,
        mine = json['mine'] as bool,
        at = DateTime.parse(json['createdAt'] as String).toLocal();
  final String id, text;
  final bool mine;
  final DateTime at;
}
